extends "res://outils/tests/test_camp.gd"
## Premier jour : 8 personnes arrivent, l'une tire la charrette qui porte de quoi bâtir la grande
## tente ; le joueur choisit l'endroit, elles la montent. Rien d'autre avant elle. En cinq parties, à lancer en
## même temps : godot --headless --path . -s res://outils/tests/test_depart.gd -- arrivee|tente|loin|souris|garder

const Village := preload("res://bench/ages/village.gd")
const Age1 := preload("res://bench/ages/age1.gd")
const Journal := preload("res://outils/tests/test_age4.gd").Journal

var journal := Journal.new()


func _tout() -> void:
	Fichier.chemin = "user://essai_depart_%s.json" % (OS.get_cmdline_user_args() + PackedStringArray(["tout"]))[0]
	Preferences.chemin = "user://essai_depart.cfg"
	OS.add_logger(journal)
	var args := OS.get_cmdline_user_args()
	var parties := {"arrivee": _arrivee, "tente": _tente, "loin": _loin, "souris": _souris, "garder": _garder}
	for p in parties:
		if args.is_empty() or p in args:
			await ouvrir({"action": "nouveau", "graine": 4242})
			await parties[p].call()
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs.slice(0, 3)))
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func tireur() -> Array:
	return c.gens.gens.filter(func(p): return c.gens.tire(p))


## Fait passer le temps jusqu'à ce que la condition soit vraie ; rend les secondes, ou -1.
func jusqua(cond: Callable, limite: float) -> float:
	var t := 0.0
	while t < limite:
		if cond.call():
			return t
		c.avancer(0.5)
		t += 0.5
	return -1.0


func _arrivee() -> void:
	var g: Array = c.gens.gens
	var v = c.village
	check("8 personnes, une seule tire la charrette", g.size() == 8 and tireur().size() == 1)
	check("la charrette est pleine, rien n'est bâti", v.charrette.get("pleine", false) and v.batiments.is_empty() and not v.monte())
	var loin := INF
	for p in g:
		loin = minf(loin, p.pos.distance_to(c.monde.site))
	check("elles arrivent de loin", loin > 8.0, "%.0f m" % loin)
	await images(4)
	var vues := g.filter(func(p): return Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(-40.0).has_point(corps(p)))
	check("tout le monde est à l'image", vues.size() == 8, "%d" % vues.size())
	check("la charrette aussi", Rect2(Vector2.ZERO, root.get_visible_rect().size).has_point(ecran(v.charrette.pos, 0.6)))
	var d0: float = v.charrette.pos.distance_to(c.monde.site)
	c.avancer(3.0)
	var t: Array = tireur()
	check("la charrette suit celle qui la tire", t.size() == 1 and v.charrette.pos.distance_to(c.monde.site) < d0 - 1.0 and absf(v.charrette.pos.distance_to(t[0].pos) - 2.3) < 0.8, "%.1f → %.1f m" % [d0, v.charrette.pos.distance_to(c.monde.site)])
	var s := jusqua(func(): return g.all(func(p): return p.ordre.is_empty() or p.ordre.get("type", "") == ""), 120.0)
	check("tout le monde s'arrête au camp", s >= 0.0 and g.all(func(p): return p.pos.distance_to(c.monde.site) < 9.0), "%.0f s" % s)
	check("aucune route avant la tente", v.routes.reseau().is_empty())
	var libres: Array = Age1.BATS.keys().filter(func(x): return v.verrou(x) == "")
	check("rien d'autre ne se bâtit", libres == ["tente"] and Age1.BATS.keys().all(func(x): return x == "tente" or v.manque(x) == ["tente"]), str(libres))
	check("rien ne se cherche", Age1.EVOS.keys().all(func(x): return v.manque(x) == ["tente"]))


func _tente() -> void:
	var v = c.village
	jusqua(func(): return c.gens.sans_ouvrage().size() == 8, 120.0)
	var ou: Vector2 = v.caler(c.monde.site)
	check("l'endroit de l'arrivée convient", v.refus("tente", ou) == "", v.refus("tente", ou))
	var b: Dictionary = v.fonder("tente", ou)
	check("la grande tente est en chantier", not b.is_empty() and not v.monte())
	check("une seule à la fois", v.verrou("tente") != "", v.verrou("tente"))
	c.gens.employer(c.gens.gens, b)
	var s := jusqua(func(): return v.monte(), 400.0)
	check("les huit la montent", s > 0.0, "%.0f s" % s)
	check("la charrette est vide", not v.charrette.get("pleine", true))
	check("elle portait juste de quoi la bâtir", c.gens.stock.bois == 0 and c.gens.stock.pierre == 0 and Age1.CHARRETTE == {"bois": Age1.BATS.tente.bois, "pierre": Age1.BATS.tente.pierre}, str(c.gens.stock))
	check("la grande tente loge les huit", v.logements() == 8 and v.a_loger() == 8)
	check("et ouvre le reste", v.verrou("abri") != "Demande : Grande tente communautaire" and v.empeche(v.batiments[0], "A1") != "Demande : Grande tente communautaire", v.verrou("abri"))
	check("les routes partent d'elle", not v.routes.reseau().is_empty())
	check("elle ne se démolit pas", v.batiments.has(0) and _demolir(v))


func _demolir(v) -> bool:
	v.retirer(v.batiments[0])
	return v.batiments.has(0)


## La grande tente posée loin : rien ne se bâtit avant que la charrette arrive.
func _loin() -> void:
	var v = c.village
	jusqua(func(): return c.gens.sans_ouvrage().size() == 8, 120.0)
	# Avant la grande tente, on récolte déjà, et l'on rapporte à la charrette.
	var baies := proche("baies")
	var p = c.gens.gens.filter(func(q): return not c.gens.tire(q))[0]
	c.gens.recolter([p], baies)
	jusqua(func(): return c.gens.stock.nourriture > 0, 120.0)
	check("on récolte avant la grande tente, et l'on rapporte à la charrette", c.gens.stock.nourriture > 0 and p.pos.distance_to(v.charrette.pos) < 6.0, "%d, à %.0f m" % [c.gens.stock.nourriture, p.pos.distance_to(v.charrette.pos)])
	var ou := Vector2.INF
	for k in 24:
		var q: Vector2 = v.caler(c.monde.site + Vector2.from_angle(TAU * k / 24.0) * 40.0)
		if ou == Vector2.INF and v.refus("tente", q) == "" and not c.monde.chemin(v.charrette.pos, q).is_empty():
			ou = q
	check("un autre endroit, à 40 m", ou != Vector2.INF)
	var b: Dictionary = v.fonder("tente", ou)
	check("le milieu du camp est là où on la pose", c.monde.site == ou)
	var sans: Array = c.gens.gens.filter(func(q): return not c.gens.tire(q))
	c.gens.employer(sans, b)   # sans celle qui tire
	jusqua(func(): return sans.any(func(q): return q.pos.distance_to(ou) < 9.0), 60.0)
	var trop_tot := 0.0
	var s := 0.0
	while not v.charrette_a(b) and s < 120.0:
		c.avancer(0.5)
		s += 0.5
		if not v.charrette_a(b):
			trop_tot = maxf(trop_tot, b.fait)
	check("la charrette y va d'elle-même", v.charrette_a(b), "%.0f s, à %.0f m" % [s, v.charrette.pos.distance_to(v.centre(b))])
	check("rien ne se bâtit avant qu'elle arrive", trop_tot == 0.0, str(trop_tot))
	check("puis la tente se monte", jusqua(v.monte, 300.0) >= 0.0)
	check("plus personne ne la tire", tireur().is_empty(), str(tireur().size()))
	# On la reprend.
	c.gens.tirer(c.gens.gens.slice(0, 3))
	jusqua(func(): return tireur().size() == 1, 60.0)
	check("une seule des trois reprend les brancards", tireur().size() == 1 and tireur()[0] in c.gens.gens.slice(0, 3))
	check("les deux autres la suivent", jusqua(func(): return c.gens.gens.slice(0, 3).all(func(q): return q.pos.distance_to(v.charrette.pos) < 5.0), 60.0) >= 0.0)
	var la: Vector2 = v.charrette.pos
	c.gens.aller(tireur(), c.monde.point_libre(la + Vector2(20.0, 0.0)))
	var qui = tireur()[0]
	c.avancer(4.0)
	var d0: Vector2 = qui.pos
	c.avancer(1.0)
	check("vide ou pleine, elle ralentit qui la tire", qui.pos.distance_to(d0) < c.gens.VITESSE * 0.75 and v.charrette.pos.distance_to(la) > 3.0, "%.2f m/s" % qui.pos.distance_to(d0))


## Le premier jour comme le joueur le fait : au rectangle, puis Bâtir, puis un clic.
func _souris() -> void:
	var v = c.village
	jusqua(func(): return c.gens.sans_ouvrage().size() == 8, 120.0)
	await voir(c.monde.site, 40.0)
	var r := Rect2(corps(c.gens.gens[0]), Vector2.ZERO)
	for p in c.gens.gens:
		r = r.expand(corps(p))
	r = r.grow(30.0)
	await rectangle(r.position, r.end)
	check("le rectangle prend les huit", c.commandes.choix.size() == 8, str(c.commandes.choix.size()))
	await touche(KEY_B)
	await images(3)
	check("« Bâtir » ne montre que la grande tente", c.hud.ordres.cases.size() == 1 and "tente" in c.hud.ordres.cases[0].etat.get_bound_arguments(), str(c.hud.ordres.cases.size()))
	c.hud.ordres.cases[0].bouton.pressed.emit()
	await images(2)
	check("on la tient à la souris", c.commandes.pose == "tente", c.commandes.pose)
	await clic(ecran(c.monde.site))
	check("un clic la pose, les huit s'y mettent", v.batiments.has(0) and c.gens.gens.filter(func(p): return p.ordre.get("type", "") in ["batir", "tirer"]).size() == 8, str(c.gens.gens.map(func(p): return p.ordre.get("type", ""))))
	await images(3)
	check("un chantier se voit", c.dessin._batis.has(0) and c.dessin._charrette.has("noeud"))
	jusqua(v.monte, 400.0)
	await images(3)
	check("la grande tente est debout", v.monte())
	# La charrette, à la souris.
	c.commandes.choisir([c.gens.gens[3]])
	await voir(v.charrette.pos, 26.0)
	eloigner(v.charrette.pos)
	for p in c.gens.gens:   # personne devant elle
		p.pos = c.monde.point_libre(v.charrette.pos + Vector2(-14.0 - p.n, 4.0))
	await images(3)
	await bouger(ecran(v.charrette.pos, 0.7))
	check("la souris sur la charrette : « Tirer la charrette »", c.commandes.intention() == "Tirer la charrette", c.commandes.intention())
	await clic(ecran(v.charrette.pos, 0.7), MOUSE_BUTTON_RIGHT)
	jusqua(func(): return tireur().size() == 1, 60.0)
	check("un clic droit : elle la tire", tireur() == [c.gens.gens[3]])
	c.commandes.choisir([])
	await clic(ecran(v.charrette.pos, 0.7))
	await images(3)
	check("un clic gauche dit qui la tire", c.commandes.objet.get("genre", "") == "charrette" and c.hud._titre.text == "Charrette", str(c.commandes.objet))


func _garder() -> void:
	c.avancer(4.0)
	var v = c.village
	var p0: Vector2 = v.charrette.pos
	c.enregistrer()
	await ouvrir({"action": "reprendre"})
	check("reprise : la charrette est là, tirée", c.village.charrette.pos.distance_to(p0) < 0.5 and tireur().size() == 1 and c.village.charrette.pleine)
	check("reprise : toujours pas de tente", not c.village.monte())
