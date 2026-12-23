extends SceneTree
## Intervention I-01-09 : état des bâtiments, « hp » et « occ », retrait de « bad »
## (05_03 §C.2, §C.4, §L ; décision D-3 A du 12 déc. 2026 : pas de relais du déclin).
##
## T-LOG-07 (partie dynamique ; la partie statique est la règle C-02 de controle_code.py),
## T-LOG-13 (migration), critère « même nombre de bâtiments abandonnés au premier jour »,
## condamnation et démolition, city_life.damage, faillite et moral bas sans dégradation,
## sauvegarde des statuts. Emplacement 4, nettoyé à la fin.
##     godot --headless --path . -s res://outils/tests/test_i0109.gd

const SaveMigrations = preload("res://bench/save_migrations.gd")
const FIXTURES := "res://outils/tests/sauvegardes_v10/"

var g
var t := 0.0
var started := false
var ok := 0
var ko := 0


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _effacer(s: int) -> void:
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_%d." % s):
			dir.remove(fname)


func _ecrire(s: int, d: Dictionary) -> void:
	_effacer(s)
	var f := FileAccess.open("user://ville_%d.json" % s, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


func _nb_abandonnes() -> int:
	var n := 0
	for b in g._bld.values():
		if g.is_abandoned(b):
			n += 1
	return n


func _sans_bad() -> bool:
	for b in g._bld.values():
		if b.has("bad"):
			return false
	return true


## Un logement vidé de ses habitants, avec réseaux, hors chantier et hors incendie.
func _logement_vide(exclus: Array) -> int:
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and not exclus.has(id) and float(b.get("build", 0.0)) <= 0.0 and int(b.get("fire", 0)) == 0 \
				and int(b.get("occ", 0)) == g.OCC_OCCUPIED:
			g._citizens.evict(id)
			if g._citizens.home_count(id) == 0:
				return id
	return -1


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)

	# --- Migration : règles de 05_03 §L sur des données construites (fonction pure).
	var hab := PackedInt32Array([11, 11, 14])   # bid des logements où habitent des personnes suivies
	var d0 := {"buildings": [
		{"bid": 10, "k": 1, "bad": 0},              # logement vide → vacant
		{"bid": 11, "k": 1, "bad": 0},              # logement habité → occupé
		{"bid": 12, "k": 1, "bad": 3},              # logement vide, ancien abandon → abandonné
		{"bid": 14, "k": 1, "bad": 4, "hp": 80.0},  # logement habité, ancien abandon → occupé, hp ≤ 30
		{"bid": 15, "k": 2, "bad": 3},              # commerce inactif → abandonné
		{"bid": 16, "k": 1, "bad": 6},              # ruine → condamné
		{"bid": 17, "k": 2, "bad": 2},              # hp absent → 100 − 20 × 2
		{"bid": 18, "k": 10, "bad": 0, "hp": 55.0}], # service, hp gardé
		"people": {"n": 3, "home": SaveMigrations.b64(hab.to_byte_array())}}
	var rep: Array = []
	SaveMigrations._occ_depuis_bad(d0, 40, rep, "essai")
	var e: Array = d0.buildings
	var oc := e.map(func(x): return int(x.get("oc", -1)))
	check("migration : statuts selon 05_03 §L (vacant, occupé, abandonné, occupé délabré, abandonné, condamné, occupé, occupé)",
		oc == [1, 0, 2, 0, 2, 3, 0, 0], str(oc))
	check("migration : dates et points d'état (vacant depuis 40, condamné le 40, hp 30 et 60, hp gardé)",
		int(e[0].get("vs", -1)) == 40 and int(e[5].get("co", -1)) == 40 and float(e[3].hp) == 30.0 and float(e[6].hp) == 60.0
		and float(e[7].hp) == 55.0 and float(e[2].hp) == 40.0 and float(e[5].hp) == 10.0,
		"(hp : %s)" % str(e.map(func(x): return x.get("hp"))))
	check("migration : plus aucune clé « bad », rapport écrit", e.all(func(x): return not x.has("bad")) and rep.size() == 1
		and str(rep[0]).contains("4 anciens abandonnés") and str(rep[0]).contains("1 occupés délabrés"), str(rep))
	# Format 11 écrit avant I-01-09 (« bad » sans « oc ») : converti par migrate(), format inchangé.
	var d11 := {"version": 11, "clock": {"day": 7}, "buildings": [{"bid": 1, "k": 2, "bad": 3}, {"bid": 2, "k": 2, "bad": 0}]}
	var m11 := SaveMigrations.migrate(d11, g._save_ctx())
	var b11: Array = m11.data.buildings
	check("format 11 d'avant I-01-09 : « bad » converti, format 11 gardé, fichier lu non modifié",
		int(b11[0].oc) == 2 and int(b11[1].oc) == 0 and not b11[0].has("bad") and int(m11.data.version) == 11 and d11.buildings[0].has("bad"))

	# --- T-LOG-13 : sauvegarde de format 10 (emplacement 3 de référence) chargée.
	var src3: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "ville_3.json"))
	_ecrire(4, src3)
	var l3: bool = await g._load(4)
	var n_p3 := int(src3.people.get("n", 0)) if src3.get("people") is Dictionary else 0
	var ligne := ""
	for l in g._load_report:
		if str(l).contains("état des bâtiments"):
			ligne = str(l)
	check("T-LOG-13 : emplacement 3 (format 10) chargé, aucun « bad », population et bâtiments inchangés, conversion signalée",
		l3 and _sans_bad() and g._bld.size() == (src3.buildings as Array).size() and g._citizens.count == n_p3 and ligne != "",
		"(%d bâtiments, %d personnes ; « %s »)" % [g._bld.size(), g._citizens.count, ligne])

	# --- Critère d'acceptation : même nombre de bâtiments abandonnés au premier jour après la
	# migration. Ville de référence de format 10 où l'on pose d'anciens abandons sur des
	# bâtiments vides (logements sans personne suivie, commerces) et quelques ruines.
	var src6: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURES + "ville_6.json"))
	var homes := Marshalls.base64_to_raw(str(src6.people.home)).to_int32_array()
	var habite := {}
	for h in homes:
		habite[h] = true
	var poses := {"res": 0, "com": 0, "ruine": 0, "habite": 0}
	var blds6: Array = src6.buildings
	for r in blds6.size():
		var bb: Dictionary = blds6[r]
		if float(bb.get("bu", 0.0)) > 0.0:
			continue
		if int(bb.k) == 1 and not habite.has(r) and poses.res < 15:
			bb["bad"] = 3 + poses.res % 3
			poses.res += 1
		elif int(bb.k) == 1 and not habite.has(r) and poses.ruine < 2:
			bb["bad"] = 6
			poses.ruine += 1
		elif int(bb.k) == 1 and habite.has(r) and poses.habite < 3:
			bb["bad"] = 3
			poses.habite += 1
		elif int(bb.k) == 2 and poses.com < 5:
			bb["bad"] = 4
			poses.com += 1
	var anciens := 0
	for bb in blds6:
		if int(bb.get("bad", 0)) >= 3:
			anciens += 1
	_ecrire(4, src6)
	var l6: bool = await g._load(4)
	var apres_chargement := _nb_abandonnes()
	var delabres := 0
	for b in g._bld.values():
		if int(b.kind) == g.Z_RES and int(b.occ) == g.OCC_OCCUPIED and float(b.get("hp", 100.0)) <= 30.0:
			delabres += 1
	# Juste après un chargement, le premier pas de l'horloge se cale sur le jour courant sans
	# jouer ses étapes (_last_day = -1) : deux pas pour jouer réellement le premier jour.
	g._clock.run_days(1)
	var j0 := int(g._last_day)
	g._clock.run_days(1)
	var jour1 := _nb_abandonnes()
	var avec_et := 0
	for b in g._bld.values():
		if b.has("et"):
			avec_et += 1
	check("critère : même nombre de bâtiments abandonnés au premier jour (anciens abandons vides)",
		l6 and anciens == 25 and apres_chargement == anciens - poses.habite and jour1 == apres_chargement and int(g._last_day) == j0 + 1 and avec_et > 0,
		"(%d anciens bad ≥ 3 dont %d habités → %d hors service au chargement, %d au premier jour joué (jour %d, %d entreprises actives) ; %d logements habités gardés occupés et délabrés)" % [
			anciens, poses.habite, apres_chargement, jour1, int(g._last_day), avec_et, delabres])
	check("migration : les logements habités d'anciens abandons restent occupés avec hp ≤ 30 (05_03 §L)", delabres >= poses.habite,
		"(%d)" % delabres)

	# --- T-LOG-07, partie dynamique : abandon seulement si vacant depuis plus de 6 jours et hp < 30.
	var d := int(g._last_day)
	var v1 := _logement_vide([])
	var v2 := _logement_vide([v1])
	var o1 := -1
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_RES and g._citizens.home_count(id) > 0 and int(b.occ) == g.OCC_OCCUPIED and float(b.get("build", 0.0)) <= 0.0 \
				and int(b.get("fire", 0)) == 0:
			o1 = id
			break
	g._bld[v1].hp = 25.0
	g._bld[v2].hp = 35.0
	g._bld[o1].hp = 25.0
	g._daily_occupancy()
	var vac_ok: bool = int(g._bld[v1].occ) == g.OCC_VACANT and int(g._bld[v1].vacant_since) == d and int(g._bld[v2].occ) == g.OCC_VACANT
	check("logement vidé : vacant, avec sa date", vac_ok, "(occ %d, depuis %d, jour %d)" % [int(g._bld[v1].occ), int(g._bld[v1].get("vacant_since", -9)), d])
	g._last_day = d + 6
	g._bld[v1].hp = 25.0
	g._daily_occupancy()
	var a6: bool = int(g._bld[v1].occ) == g.OCC_VACANT
	g._last_day = d + 7
	g._bld[v1].hp = 25.0
	g._bld[v2].hp = 35.0
	g._bld[o1].hp = 25.0
	g._daily_occupancy()
	check("T-LOG-07 : vacant 6 jours avec hp 25 → encore vacant ; 7 jours → abandonné", a6 and int(g._bld[v1].occ) == g.OCC_ABANDONED and g.is_abandoned(g._bld[v1]))
	check("T-LOG-07 : vacant 7 jours avec hp 35 → vacant ; habité avec hp 25 → occupé",
		int(g._bld[v2].occ) == g.OCC_VACANT and int(g._bld[o1].occ) == g.OCC_OCCUPIED and not g.is_abandoned(g._bld[o1]))
	var fonce: bool = (g._bld[v1].col as Color).r < (g._bld[v1].base as Color).r
	g._citizens._scan_homes()
	check("abandon : façade assombrie, plus proposé à la location", fonce and not g._citizens._res_ids.has(v1))

	# --- Condamnation sous 10 points, démolition 6 jours plus tard.
	g._last_day = d + 8
	g._bld[o1].hp = 5.0
	g._daily_occupancy()
	var cond_ok: bool = int(g._bld[o1].occ) == g.OCC_CONDEMNED and int(g._bld[o1].condemned_on) == d + 8 and g._citizens.home_count(o1) == 0
	check("hp < 10 : condamné, habitants évacués", cond_ok, "(occ %d, habitants %d)" % [int(g._bld[o1].occ), g._citizens.home_count(o1)])
	g._last_day = d + 13
	g._daily_occupancy()
	var encore: bool = g._bld.has(o1)
	g._last_day = d + 14
	g._daily_occupancy()
	check("condamné : encore debout 5 jours après, démoli au 6e", encore and not g._bld.has(o1))
	g._last_day = d

	# --- city_life.damage remplace l'ancien cran de dispatch.gd:404 (incendie maîtrisé tard).
	var fid := -1
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) == g.Z_COM and int(b.occ) == g.OCC_OCCUPIED and float(b.get("hp", 100.0)) >= 50.0 and float(b.get("build", 0.0)) <= 0.0:
			fid = id
			break
	var hp_f := float(g._bld[fid].get("hp", 100.0))
	g._bld[fid].fire = 1
	g._dispatch._fire_result({"bld": fid}, g._dispatch.FIRE_SAVE + 30.0)
	check("incendie maîtrisé tard : 20 points d'état perdus, aucun « bad », pas d'abandon",
		absf(float(g._bld[fid].hp) - (hp_f - 20.0)) < 0.01 and not g._bld[fid].has("bad") and not g.is_abandoned(g._bld[fid]),
		"(hp %.1f → %.1f)" % [hp_f, float(g._bld[fid].hp)])
	check("damage() : dégât appliqué, effondrement signalé à 0", not g.damage(fid, 10.0, "essai") and absf(float(g._bld[fid].hp) - (hp_f - 30.0)) < 0.01
		and g.damage(fid, 500.0, "essai") and float(g._bld[fid].hp) == 0.0)
	g._bld[fid].hp = 100.0

	# --- Décision D-3 A : ni la faillite ni le moral bas ne dégradent plus un bâtiment.
	var cid := -1
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if g._economy.is_business(int(b.kind)) and b.has("et") and int(b.occ) == g.OCC_OCCUPIED:
			cid = id
			break
	if cid < 0:
		check("faillite : une entreprise active trouvée", false)
		_effacer(4)
		quit(1)
		return
	var hp_c := float(g._bld[cid].get("hp", 100.0))
	g._economy.bankrupt(cid)
	# I-03-03 (T-ECO-16, mise à jour justifiée) : sans repreneur immédiat, le local fermé est
	# vacant (statut d'occupation « vacant ») ; toujours ni abîmé ni abandonné (D-3 A).
	check("faillite : local vacant, bâtiment ni abîmé ni abandonné", g._bld.has(cid) and int(g._bld[cid].occ) == g.OCC_VACANT
		and float(g._bld[cid].get("hp", 100.0)) == hp_c and not g._bld[cid].has("bad"),
		"(bâtiment %d : %s)" % [cid, str({"occ": g._bld[cid].get("occ"), "hp": g._bld[cid].get("hp"), "kind": g._bld[cid].kind}) if g._bld.has(cid) else "absent"])
	var n_b: int = g._bld.size()
	var n_ab := _nb_abandonnes()
	for b in g._bld.values():
		b.sat = 0.05
	g._month_update()
	check("fin de mois avec moral très bas : aucun bâtiment abandonné ni démoli pour cette raison",
		g._bld.size() == n_b and _nb_abandonnes() == n_ab, "(%d → %d bâtiments, %d → %d hors service)" % [n_b, g._bld.size(), n_ab, _nb_abandonnes()])

	# --- Sauvegarde : statuts, dates et points d'état conservés (T-LOG-12, partie statuts).
	var cnd := _logement_vide([v1, v2])
	g._bld[cnd].hp = 4.0
	g._daily_occupancy()
	var avant := {}
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		avant[id] = [int(b.occ), int(b.get("vacant_since", -1)), int(b.get("condemned_on", -1)), snappedf(float(b.get("hp", 100.0)), 0.01)]
	g._save(4)
	var txt := FileAccess.get_file_as_string("user://ville_4.json")
	var lr: bool = await g._load(4)
	var memes := 0
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if avant.has(id) and avant[id] == [int(b.occ), int(b.get("vacant_since", -1)), int(b.get("condemned_on", -1)), snappedf(float(b.get("hp", 100.0)), 0.01)]:
			memes += 1
	var f2: bool = (g._bld[v1].col as Color).r < (g._bld[v1].base as Color).r
	check("sauvegarde : statuts, dates et hp identiques après rechargement, façade de l'abandon gardée",
		lr and memes == avant.size() and g._bld.size() == avant.size() and int(g._bld[cnd].occ) == g.OCC_CONDEMNED and f2,
		"(%d / %d bâtiments)" % [memes, avant.size()])
	check("sauvegarde : aucune clé « bad » écrite", not txt.contains("\"bad\"") and txt.contains("\"oc\""))
	check("nouveaux bâtiments et bâtiments chargés : aucun « bad »", _sans_bad())

	_effacer(4)
	print("TEST I-01-09 : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _process(delta: float) -> bool:
	t += delta
	if not started and t > 0.5:
		started = true
		_run()
	return false
