extends SceneTree
## I-02-04, audit (lecture seule sur le jeu) : ce que la formation des ménages trouverait dans
## une ville de jeu. Même ville que test_i0203 (4 000 habitants avec agents), puis 60 jours de
## naissances et de décès (I-02-03). Relevés aux jours 0, 30 et 60 :
## - jeunes adultes de 18 à 30 ans chez leurs parents (adulte d'au moins 18 ans de moins que
##   l'adulte le plus âgé du ménage) ; adultes seuls de 20 à 50 ans, par sexe ; couples ;
##   adultes seuls avec enfants ;
## - places libres (capacité − habitants), bâtiments avec au moins 1 ou 2 places ;
## - loyer d'un ménage d'une personne dans les bâtiments qui ont la place, comparé à 40 % et
##   54 % du revenu d'un jeune adulte (salaire du profil s'il a un emploi, sinon aide 950 €).
## Rien n'est écrit dans le jeu ; emplacement 4, nettoyé à la fin.
##     godot --headless --path . -s res://CITE_SIMULATION_SOCIETALE/rapports/journaux_I-02-04/audit/sonde_i0204.gd

const Cit = preload("res://bench/citizens.gd")
const HH = preload("res://bench/households.gd")

var g
var c
var t := 0.0
var started := false


func _initialize() -> void:
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _process(delta: float) -> bool:
	t += delta
	if not started and g != null and g._booted:
		started = true
		_run()
	return t > 1200.0


func _run() -> void:
	g._ui._close_menu()
	g._set_speed(0.0)
	await frames(2)
	await g._new_game(0, "Sonde I-02-04", 900000.0)
	c = g._citizens
	c.indiv_max = 10000
	g._diag._auto_city()
	for i in 3000:
		g._spawn_one()
	for b in g._bld.values():
		b.build = 0.0
	g._settle_demand = 4000.0
	g._compute_effects()
	g._compute_stats()
	g._set_speed(4.0)
	await create_timer(10.0).timeout
	g._set_speed(0.0)
	await frames(2)
	_releve(0)
	for k in 60:
		g._clock.run_days(1)
		await frames(1)
		if k == 29 or k == 59:
			_releve(k + 1)
	print("SONDE FIN")
	var dir := DirAccess.open("user://")
	for fname in dir.get_files():
		if fname.begins_with("ville_4."):
			dir.remove(fname)
	quit()


func _releve(jour: int) -> void:
	var day: int = c.today()
	var jeunes := 0
	var jeunes_emploi := 0
	var seuls := [0, 0]
	var seuls_enf := 0
	var couples := [0, 0, 0]    # femme-homme, femme-femme, homme-homme
	var adultes_menage_plus := 0   # ménages de 3 adultes ou plus
	var profils_jeunes := [0, 0, 0, 0, 0, 0]
	for h in c.hh.n:
		var w := int(c.hh.weight[h])
		var ad := []
		var enf := 0
		for k in c.hh.size[h]:
			var i: int = c.hh.member(h, k)
			if int(c._age[i]) == 0:
				enf += 1
			else:
				ad.append(i)
		if ad.size() >= 3:
			adultes_menage_plus += w
		var amax := -1
		for i in ad:
			amax = maxi(amax, c.age_years(i, day))
		for i in ad:
			var a: int = c.age_years(i, day)
			if a >= 18 and a <= 30 and a <= amax - 18:
				jeunes += w
				profils_jeunes[int(c.hh.prof[h])] += w
				if int(c._job[i]) == 1:
					jeunes_emploi += w
		if ad.size() == 1:
			var a: int = c.age_years(ad[0], day)
			if enf > 0:
				seuls_enf += w
			elif a >= 20 and a <= 50:
				seuls[int(c._sex[ad[0]])] += w
		elif ad.size() >= 2:
			# Couple : les deux adultes les plus âgés, à 5 ans d'écart au plus (règle d'I-02-03).
			ad.sort_custom(func(x, y): return c.age_years(x, day) > c.age_years(y, day))
			var a0: int = c.age_years(ad[0], day)
			var a1: int = c.age_years(ad[1], day)
			if absi(a0 - a1) <= Cit.COUPLE_GAP:
				var s := int(c._sex[ad[0]]) + int(c._sex[ad[1]])
				couples[[1, 0, 2][s]] += w   # sexe 0 = femme
	# Places libres et loyers d'un ménage d'une personne.
	var cap := 0
	var libres := 0
	var b1 := 0
	var b2 := 0
	var nres := 0
	var loyers := []
	var loyers_soc := []
	for id in g._bld.keys():
		var b: Dictionary = g._bld[id]
		if int(b.kind) != g.Z_RES or g.is_abandoned(b):
			continue
		nres += 1
		var cp: int = c._capacity(b)
		var occ: int = c.home_count(id)
		cap += cp
		libres += maxi(0, cp - occ)
		if cp - occ >= 1:
			b1 += 1
			var r: float = HH.rent_for(g, b, 1)
			if bool(b.get("soc", false)):
				loyers_soc.append(r)
			else:
				loyers.append(r)
		if cp - occ >= 2:
			b2 += 1
	loyers.sort()
	loyers_soc.sort()
	print("SONDE jour %d : population %d, %d ménages, %d habitants pour une capacité de %d (%d places libres) ; %d bâtiments d'habitation, %d avec au moins 1 place, %d avec au moins 2" %
		[jour, c.total(), c.hh.n, c.total(), cap, libres, nres, b1, b2])
	print("SONDE jour %d : jeunes de 18 à 30 ans chez leurs parents %d (dont %d en emploi ; par profil du ménage %s) ; adultes seuls de 20 à 50 ans sans enfant : femmes %d, hommes %d ; adultes seuls avec enfants %d ; couples femme-homme %d, femme-femme %d, homme-homme %d ; ménages de 3 adultes ou plus %d" %
		[jour, jeunes, jeunes_emploi, str(profils_jeunes), seuls[0], seuls[1], seuls_enf, couples[0], couples[1], couples[2], adultes_menage_plus])
	for inc in [950.0, 1450.0, 2300.0, 4200.0]:
		var n40 := 0
		var n54 := 0
		for r in loyers:
			n40 += int(r <= 0.40 * inc)
			n54 += int(r <= 0.54 * inc)
		var s40 := 0
		for r in loyers_soc:
			s40 += int(r <= 0.40 * inc)
		print("SONDE jour %d : revenu %.0f € : loyers d'une personne abordables à 40 %% dans %d bâtiments libres sur %d (à 54 %% : %d) ; logement social à 40 %% : %d sur %d" %
			[jour, inc, n40, loyers.size(), n54, s40, loyers_soc.size()])
	if loyers.size() > 0:
		print("SONDE jour %d : loyer d'une personne, bâtiments libres : min %.0f, médian %.0f, max %.0f" % [jour, loyers[0], loyers[loyers.size() / 2], loyers[loyers.size() - 1]])
