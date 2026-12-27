extends SceneTree
## Gestion de la ville, en « Carte vivante » : de vrais clics sur la liste, le plan, le volet, la frise,
## les fenêtres, la recherche, les réglages et les épingles ; chiffres comparés à ceux du jeu ; sauvegardes.
## godot --headless --path . -s res://outils/tests/test_vivante.gd -- [parties]
## parties : chiffres plan jours recherche solutions reglages dossiers epingles sauvegarde mouvements (toutes sinon).
## Doit finir par « TEST vivante : N réussis, 0 échecs ».

const VilleRef := preload("res://outils/tests/ville_ref.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Blocs := preload("res://bench/gestion/blocs.gd")
const Bloc := preload("res://bench/gestion/bloc.gd")
const Plan := preload("res://bench/gestion/plan.gd")
const Lieux := preload("res://bench/gestion/memoire_lieux.gd")
const Courbe := preload("res://bench/gestion/courbe.gd")
var g
var ge                   # gestion.gd
var c                    # carte_ville.gd
var ch                   # chiffres.gd
var _ou := Vector2.ZERO  # dernière place de la souris
var ok := 0
var ko := 0


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, "" if cond else detail])


func images(n := 3) -> void:
	for i in n:
		await process_frame


func souris(p: Vector2, bas = null) -> void:
	var q := root.get_final_transform() * p
	var m := InputEventMouseMotion.new()
	m.relative = q - _ou
	_ou = q
	m.position = q
	m.global_position = q
	if bas == null and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
	Input.parse_input_event(m)
	await images(2)
	if bas != null:
		var e := InputEventMouseButton.new()
		e.position = q
		e.global_position = q
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = bas
		Input.parse_input_event(e)
		await images(2)


func clic(n: Control) -> void:
	for d in c.find_children("*", "ScrollContainer", true, false):
		if d.is_ancestor_of(n):
			d.ensure_control_visible(n)
			await images(3)
	await souris(milieu(n), true)
	await souris(milieu(n), false)


func touche(code: int, signe := 0) -> void:
	for bas in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.unicode = signe if bas else 0
		e.pressed = bas
		Input.parse_input_event(e)
		await images(1)


func milieu(n: Control) -> Vector2:
	return n.get_global_rect().get_center()


## Bouton visible qui porte ce texte, ou ce nom d'accessibilité.
func bouton(sous: Node, texte: String) -> Button:
	for b in sous.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text == texte or b.accessibility_name.begins_with(texte)):
			return b
	return null


## Bloc visible, dans le volet ou dans la fenêtre.
func bloc(id: String):
	for b in c.find_children("*", "Control", true, false):
		if b is Bloc and b.id == id and b.is_visible_in_tree():
			return b
	return null


func blocs() -> Array:
	return c._volet.get_children().filter(func(b): return b is Bloc).map(func(b): return b.id)


## Grand nombre en tête du volet.
func grand() -> String:
	for n in c._volet.get_children():
		if n is Briques.Grand:
			return n.nombre.text
	return ""


func titre() -> String:
	for n in c._volet.get_children():
		if n is Briques.Tete:
			return n._titre.text
	return ""


## Un point du plan où il y a un bâtiment : [point, bâtiment].
func un_batiment() -> Array:
	var coin: Vector2 = c.plan.get_global_rect().position
	for y in range(int(c.plan.size.y) - 120, 120, -6):   # d'en bas : pas dans le quartier 0
		for x in range(200, int(c.plan.size.x) - 200, 6):
			var p := Vector2(x, y)
			var o: int = c.plan._trouver((p - c.plan._fond.position) / c.plan._fond.scale.x)
			if o >= 0 and not c.plan._noms.any(func(n): return n[0].grow(4.0).has_point(p)) and int(g._bld[c.plan.batiment(o)].kind) == 1:
				return [coin + p, c.plan.batiment(o)]
	return []


func ligne(sous: Node, nom: String):
	for l in sous.find_children("*", "Button", true, false):
		if l is Briques.Ligne and l.is_visible_in_tree() and str(l.d.get("nom", "")).begins_with(nom):
			return l
	return null


func _initialize() -> void:
	Preferences.chemin = "user://test_vivante.cfg"
	DirAccess.remove_absolute(Preferences.chemin_gestion())
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while not g._booted:
		await process_frame
	await VilleRef.build(g)
	root.size = Vector2i(1920, 1080)
	g._set_speed(0.0)
	g._milestone = 5
	g._refresh_locks()
	g._fx.reduce = true
	ge = g._gestion
	c = ge.carte
	ch = ge.ch
	for d in 9:   # neuf jours d'histoire, avec des vols connus
		g._last_day += 1
		if d > 0:
			g._ledger.post("sinistres", -700.0)
		ge.on_day()
	await images(5)
	var a := OS.get_cmdline_user_args()
	for p in ["chiffres", "plan", "jours", "recherche", "solutions", "reglages", "dossiers", "epingles", "sauvegarde", "mouvements"]:
		if a.is_empty() or p in a:
			await call("_" + p)
			ge.close()
			g._fx.reduce = true
			await images(3)
	print("TEST vivante : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Ouverture et chiffres ----------------------------------------------------------------

func _chiffres() -> void:
	g._set_speed(2.0)
	await touche(KEY_G)
	check("G ouvre Gestion et met la ville en pause", ge.visible_now() and g._sim_speed == 0.0, "%s %s" % [ge.visible_now(), g._sim_speed])
	check("la liste montre les dix-neuf lignes", c.groupes().all(func(x): return x[1].all(func(k): return ligne(c._liste, c.ligne(k).nom) != null)) and c.groupes().map(func(x): return x[1].size()).reduce(func(a, b): return a + b) == 19)
	check("le moral affiché est celui du jeu", grand() == "%d\u00a0%%" % roundi(g._avg_sat * 100.0), "%s / %.3f" % [grand(), g._avg_sat])
	check("la liste et le volet disent le même chiffre", ligne(c._liste, c.ligne("moral").nom).d.val == grand(), "%s %s" % [ligne(c._liste, c.ligne("moral").nom).d.val, grand()])
	check("le chômage est le même dans le bloc et dans l'en-tête du jeu", absf(ch.valeur("chomage") - g._unemployment * 100.0) < 0.01)
	var vols: float = ch.valeur("pertes")
	check("« Vols et sinistres » : 700 € par jour donnent 21 000 € par mois", absf(vols + 21000.0) < 1.0, "%.1f" % vols)
	await clic(ligne(c._liste, "Argent et réglages"))
	check("« Argent et réglages » montre ses blocs, le plan garde ses couleurs", blocs() == c.VOLETS.argent[3] and c.calque == "moral", "%s %s" % [blocs(), c.calque])
	var l = ligne(bloc("budget"), "Vols et sinistres")
	check("cette ligne est dans « Où va l'argent »", l != null and absf(l.d.v - vols) < 1.0)
	var somme := 0.0
	for x in ch.suivi.flux[0]:
		if not ch.suivi.HORS.has(x):
			somme += ch.suivi.par_mois(x)
	check("le total est la somme des lignes", absf(ch.valeur("reel") - somme) < 1.0, "%.1f %.1f" % [ch.valeur("reel"), somme])
	var non := 0
	for b in g._bld.values():
		if int(b.kind) < g.S_POWER and float(b.get("build", 0.0)) <= 0.0 and int(b.kind) != g.Z_AGRI and not b.power:
			non += 1
	check("bâtiments sans électricité : le compte du jeu", int(ch.valeur("coupes")) == non, "%s / %d" % [ch.valeur("coupes"), non])
	check("deux repères voisins d'un axe ne disent jamais la même chose", ch.repere(8765000.0, 5000.0) == "8,765\u00a0M" and ch.repere(8760000.0, 5000.0) == "8,760\u00a0M" and ch.repere(2000000.0, 1000000.0) == "2\u00a0M" and ch.repere(-12500.0, 500.0) == "−12,5\u00a0k" and ch.repere(400.0, 200.0) == "400",
		"%s %s %s %s" % [ch.repere(8765000.0, 5000.0), ch.repere(2000000.0, 1000000.0), ch.repere(-12500.0, 500.0), ch.repere(400.0, 200.0)])
	check("tous les chiffres ont une valeur, un texte et une série", ch.F.keys().all(func(id): return is_finite(ch.valeur(id)) and ch.texte(id) != "" and ch.serie(id).size() == (1 if id in ch.INSTANTS else 9)),
		str(ch.F.keys().filter(func(id): return not is_finite(ch.valeur(id)) or (ch.serie(id).size() != 9 and not id in ch.INSTANTS))))
	var caisses: PackedFloat32Array = ch.suivi.series["argent"]
	var caisse: float = g._money
	g._money = 8600000.0
	ch.suivi.series["argent"] = PackedFloat32Array(range(9).map(func(k): return g._money + 3900.0 * (8 - k)))
	var dit: Array = ch.ecart("argent")
	g._money = caisse
	ch.suivi.series["argent"] = caisses
	check("une perte se voit même sur une grosse caisse", absf(dit[0] + 27300.0) < 1.0 and not "stable" in dit[2], str(dit))
	# Le même jour sur toutes les courbes.
	var tr: Control = null
	for x in bloc("budget").find_children("*", "Control", true, false):
		if x is Courbe.Trace:
			tr = x
	if tr == null:
		await clic(ligne(c._liste, c.ligne("moral").nom))
		for x in c._volet.find_children("*", "Control", true, false):
			if x is Courbe.Trace:
				tr = x
	var r := tr.get_global_rect()
	await souris(r.position + r.size * Vector2(0.5, 0.5))
	var j: int = Courbe.reticule.jour
	check("survoler une courbe désigne un jour, commun à toutes", j >= 0 and Courbe.reticule.source == tr, str(j))
	await souris(Vector2(5, 5))
	check("la souris partie, plus aucun jour n'est désigné", Courbe.reticule.jour < 0)
	# Un bloc agrandi, puis un chiffre, puis retour.
	await clic(ligne(c._liste, "Opinion et moral"))
	check("« Opinion et moral » montre ses blocs", blocs() == c.VOLETS.opinion[3], str(blocs()))
	await clic(bloc("causes")._titre)
	check("cliquer le titre agrandit le bloc", c.fen.montre("bloc") and c.fen.quoi == "causes")
	ge._refresh()
	var f = ligne(c.fen, "Habitants")
	check("la fenêtre donne tous les chiffres du thème", f != null and roundi(f.d.v) == roundi(g._pop), "%s / %s" % [f.d if f else null, g._pop])
	c.fen.defil.ensure_control_visible(f)
	await images(2)
	await clic(f)
	check("un chiffre s'explique d'un clic", c.fen.montre("fait") and c.fen.quoi == "pop", "%s %s %s %s" % [c.fen.genre, c.fen.quoi, milieu(f) if is_instance_valid(f) else "?", root.gui_get_hovered_control()])
	await clic(bouton(c.fen, "7 jours"))
	check("« 7 jours » change la période de toutes les courbes", c.per == 7)
	await clic(bouton(c.fen, "30 jours"))
	await clic(c.fen._retour)
	check("la flèche revient au bloc", c.fen.montre("bloc"))
	await touche(KEY_ESCAPE)
	check("Échap ferme la fenêtre, pas Gestion", not c.fen.visible and ge.visible_now())
	await clic(c._temps[4.0])
	check("les boutons de temps règlent la ville", g._sim_speed == 4.0)
	await touche(KEY_ESCAPE)
	check("Échap ferme Gestion ; la vitesse choisie dedans est gardée", not ge.visible_now() and g._sim_speed == 4.0, str(g._sim_speed))
	g._set_speed(2.0)
	await touche(KEY_G)
	await touche(KEY_G)
	check("fermée sans rien toucher, elle rend la vitesse d'avant", not ge.visible_now() and g._sim_speed == 2.0, str(g._sim_speed))
	g._set_speed(0.0)
	c.choisir("moral")


# --- Le plan ------------------------------------------------------------------------------

func _plan() -> void:
	ge.open()
	await images(3)
	var faux := []
	for k in Plan.CALQUES:
		await clic(ligne(c._liste, c.ligne(k).nom))
		var i: Array = Plan.CALQUES[k]
		var juste := func() -> bool: return grand() == ch.ecrire(ch.F[i[2]][2], ch.valeur(i[2]))
		var fin := Time.get_ticks_msec() + 1500   # la ville bouge encore : Gestion suit en une demi-seconde
		while not juste.call() and Time.get_ticks_msec() < fin:
			await process_frame
		if c.calque != k or c._titre_plan.text != i[0] or titre() != i[0] or not juste.call() or c.plan.calque != k:
			faux.append([k, c.calque, c._titre_plan.text, titre(), grand(), ch.valeur(i[2])])
	check("les seize informations : un clic colore le plan et ouvre leur volet", faux.is_empty() and Plan.CALQUES.size() == 16, str(faux))
	c.choisir("moral")
	await images(2)
	var u := un_batiment()
	var q: int = (int(g._bld[u[1]].z) >> 3) * c.plan.par_cote + (int(g._bld[u[1]].x) >> 3)
	await souris(u[0])
	check("la souris sur un bâtiment dit lequel", c.plan._bulle.visible and c.plan._bulle.texte.text != "")
	await souris(u[0], true)
	await souris(u[0], false)
	check("un clic sur le plan ouvre le quartier", c.quartier == q and c.objet < 0 and titre() == "Quartier " + g._quarter_name(q), "%d %d %s" % [c.quartier, q, titre()])
	var n := 0
	for id in g._bld:
		if (int(g._bld[id].z) >> 3) * c.plan.par_cote + (int(g._bld[id].x) >> 3) == q:
			n += 1
	check("il compte ses bâtiments", int(c.valeurs("bati")[q]) == n and c._volet.get_child(0)._sous.text.ends_with(ch.ecrire("b", n)), "%s %d %s" % [c.valeurs("bati")[q], n, c._volet.get_child(0)._sous.text])
	var moy := 0.0
	var logis := 0
	for id in g._bld:
		var b: Dictionary = g._bld[id]
		if (int(b.z) >> 3) * c.plan.par_cote + (int(b.x) >> 3) == q and int(b.kind) == 1 and float(b.get("build", 0.0)) <= 0.0:
			moy += b.sat
			logis += 1
	check("sa satisfaction est la moyenne de ses logements", absf(c.valeurs("moral")[q] - moy / maxi(logis, 1) * 100.0) < 3.0, "%.1f / %.1f" % [c.valeurs("moral")[q], moy / maxi(logis, 1) * 100.0])
	await clic(ligne(c._volet, "Eau"))
	check("dans un quartier, une autre information recolore sans en sortir", c.quartier == q and c.calque == "eau" and c.plan.calque == "eau")
	await souris(u[0], true)
	await souris(u[0], false)
	check("un second clic ouvre le bâtiment", c.objet == u[1] and titre() == ge._b_label(g._bld[u[1]]), "%d %d" % [c.objet, u[1]])
	await clic(bouton(c._volet, "Ouvrir sa fiche dans la ville"))
	check("sa fiche s'ouvre dans la ville", not ge.visible_now() and g._ui._info_id == u[1])
	g._ui.hide_info()
	ge.open()
	c.choisir("moral")   # aucun quartier choisi : le bâtiment dit le sien
	c.voir_objet(u[1])
	await images(2)
	await touche(KEY_ESCAPE)
	check("Échap remonte au quartier", c.objet < 0 and c.quartier == q and ge.visible_now())
	await touche(KEY_ESCAPE)
	check("puis à toute la ville", c.quartier < 0 and ge.visible_now())
	# Zoom et déplacement.
	var z: float = c.plan.zoom
	await clic(bouton(c._zone, "Rapprocher"))
	check("le bouton + agrandit le plan", c.plan.zoom > z, "%.2f %.2f" % [z, c.plan.zoom])
	c.plan.zoomer(2.0)
	var dec: Vector2 = c.plan._dec
	var m := milieu(c.plan)
	await souris(m, true)
	await souris(m + Vector2(30, 10))
	await souris(m + Vector2(90, 40))
	await souris(m + Vector2(90, 40), false)
	check("glisser déplace le plan sans rien choisir", c.plan._dec != dec and c.quartier < 0, "%s %s %d" % [dec, c.plan._dec, c.quartier])
	c.plan.zoomer(0.01)
	check("on ne s'éloigne pas au-delà du plan entier", is_equal_approx(c.plan.zoom, c.plan.zoom_min))
	var l: Array = c._pires().get("l", [])
	if not l.is_empty():
		var nom: String = l[0].nom
		await clic(ligne(c._volet, nom))
		check("la liste des quartiers mène au quartier", c.quartier == l[0].k and titre() == nom, "%s %s" % [titre(), nom])
	c.choisir("moral")
	c._garder()
	c.calque = "eau"
	c._charger()
	check("l'information choisie est retrouvée au prochain lancement", c.calque == "moral")
	var cf := ConfigFile.new()
	cf.set_value("gestion", "calque", "inconnu")
	cf.set_value("gestion", "epingles", ["moral", "inconnu", 3])
	cf.save(Preferences.chemin_gestion())
	c._charger()
	check("des réglages abîmés gardent ce qui est juste", Plan.CALQUES.has(c.calque) and c.epingles == ["moral"], "%s %s" % [c.calque, c.epingles])
	c.epingles = ["moral", "caisse"]
	c.choisir("moral")


# --- Revoir un jour passé --------------------------------------------------------------------

func _jours() -> void:
	ge.open()
	await images(3)
	var j: int = ch.aujourd_hui()
	check("neuf jours sont gardés quartier par quartier", ge.lieux.jours.size() == 9 and ge.lieux.premier() == j - 8, "%d %d %d" % [ge.lieux.jours.size(), ge.lieux.premier(), j])
	var f: Control = c.frise
	var x: Vector2 = f.get_global_rect().position + Vector2(f._x(j - 4), f.size.y * 0.5)
	var hier: float = ch.avant("moral", 4)
	await souris(x, true)
	await souris(x, false)
	check("tirer la frise revoit ce jour-là", c.vu == j - 4 and c._frise_titre.text.begins_with("Vous revoyez") and grand() == ch.ecrire("p", hier), "%d %s %s" % [c.vu, c._frise_titre.text, grand()])
	check("le plan montre les valeurs gardées de ce jour", c.valeurs("moral") == ge.lieux.lire(j - 4, "moral") and not c.plan.libre)
	await touche(KEY_LEFT) if f.has_focus() else c.revoir(j - 5)
	await images(2)
	check("on recule d'un jour", c.vu == j - 5, str(c.vu))
	await clic(c._frise_retour)
	check("« Revenir à aujourd'hui » revient", c.vu == -1 and c.plan.libre and not c._frise_retour.visible)
	c.revoir(j - 3)
	await touche(KEY_ESCAPE)
	check("Échap aussi, sans fermer Gestion", c.vu == -1 and ge.visible_now())
	# Un bâtiment apparu depuis n'est pas là les jours d'avant.
	var ids: Array = g._bld.keys()
	check("les bâtiments d'avant le premier relevé sont là partout", ge.lieux.debout(ids[0], j - 8))
	ge.lieux.nes[ids[0]] = j - 2
	check("un bâtiment apparu depuis n'y est pas", not ge.lieux.debout(ids[0], j - 3) and ge.lieux.debout(ids[0], j - 2))
	ge.lieux.nes[ids[0]] = -1
	var l := Lieux.new()
	var v := {"a": PackedFloat32Array([1.4, NAN, 300.0]), "b": PackedFloat32Array([0.0, 65000.0, 2.6])}
	for d in 130:
		l.noter(d, v, [7])
	check("120 jours au plus, les plus récents", l.jours.size() == Lieux.MAX and l.premier() == 10)
	var a: PackedFloat32Array = l.lire(50, "a")
	check("chaque valeur revient arrondie, « rien à dire » compris", a[0] == 1.0 and is_nan(a[1]) and a[2] == 300.0 and l.lire(50, "b")[2] == 3.0 and l.lire(5, "a").is_empty())
	var l2 := Lieux.new()
	l2.relire(JSON.parse_string(JSON.stringify(l.ecrire())))
	check("la mémoire se sauve et se relit", l2.jours == l.jours and l2.cles == l.cles and l2.nes == l.nes, "%d %s" % [l2.jours.size(), l2.nes])
	var abime: Dictionary = l.ecrire()
	abime.d = "abc"
	l2.relire(abime)
	check("abîmée, elle repart de zéro", l2.jours.is_empty() and l2.premier() == -1)


# --- Recherche ----------------------------------------------------------------------------

func _recherche() -> void:
	ge.open()
	await images(3)
	await touche(KEY_SLASH, 47)
	check("la touche / ouvre la recherche, prête à écrire", c.fen.montre("cherche") and c.fen._champ.has_focus() and c.fen._champ.text == "", c.fen.genre)
	for x in [["vols", "chiffre", "Vols et sinistres"], ["ecole", "sol", "Construire une école"], ["taxe", "commande", "Régler les impôts et les budgets"], ["emprunter", "commande", "Emprunter"], ["B2", "quartier", "Quartier"], ["abandonnés", "commande", "Liste des bâtiments"]]:
		var o: Array = ch.chercher(x[0], c.commandes())
		check("chercher « %s » trouve « %s »" % [x[0], x[2]], o.any(func(r): return r.g == x[1] and r.nom.begins_with(x[2])), str(o.map(func(r): return r.nom)))
	c.fen._champ.text = "xyzzy"
	c.fen._champ.text_changed.emit("xyzzy")
	await images(2)
	check("rien trouvé : la recherche propose un mot plus simple", c.fen._res.is_empty() and c.fen.find_children("*", "Label", true, false).any(func(n): return n.text.begins_with("Rien pour « xyzzy »")))
	c.fen._champ.text = "loyer"
	c.fen._champ.text_changed.emit("loyer")
	await images(2)
	var second: Dictionary = c.fen._res[1]
	await touche(KEY_DOWN)
	await touche(KEY_ENTER)
	check("flèche puis Entrée ouvrent le deuxième résultat", c.fen.genre != "cherche" and (second.g != "chiffre" or c.fen.quoi == second.id), "%s → %s %s" % [second.nom, c.fen.genre, c.fen.quoi])
	c.fen.fermer()
	for x in [["carte:crime", "crime"], ["carte:bus", "bus"]]:
		c.aller_commande(x[0])
		check("la recherche mène aussi au plan (%s)" % x[1], c.calque == x[1] and not c.fen.visible)
	c.choisir("moral")
	for x in c.COMMANDES:
		if not ge.visible_now():
			ge.open()
		c.aller_commande(x[3])
		await images(2)
		if x[3] == "emprunt":
			var conf = g._ui._confirmation
			check("« Emprunter » demande d'abord confirmation", conf.visible and g._loans.is_empty())
			await touche(KEY_ESCAPE)
			await images(2)
			check("Échap refuse l'emprunt, Gestion reste ouverte", not conf.visible and g._loans.is_empty() and ge.visible_now(), "%s %d %s" % [conf.visible, g._loans.size(), ge.visible_now()])
			var caisse: float = g._money
			c.aller_commande("emprunt")
			await images(2)
			await clic(bouton(conf, "Emprunter"))
			await images(2)
			check("confirmé, l'argent arrive en caisse", not conf.visible and g._loans.size() == 1 and is_equal_approx(g._money, caisse + g.LOAN_AMOUNT), "%d %.0f" % [g._loans.size(), g._money - caisse])
			continue
		check("la commande « %s » mène quelque part" % x[0], c.fen.visible)
		c.fen.fermer()


# --- Problèmes et solutions ---------------------------------------------------------------

func _solutions() -> void:
	ge.open()
	await images(3)
	var T = g.Tool
	var pb: Array = ch.problemes()
	check("chaque problème dit pourquoi, quoi faire, et son urgence", pb.size() > 0 and pb.all(func(p): return p.pourquoi != "" and p.effet != "" and int(p.sev) in [1, 2]), str(pb.map(func(p): return p.id)))
	for id in ch.SOLUTIONS:
		if not ge.visible_now():
			ge.open()
		c.ouvrir("pb", id)
		await images(2)
		var b := bouton(c.fen, "Choisir l'emplacement")
		var k: int = ch.SOLUTIONS[id][0]
		if b:
			await clic(b)
		var outil: int = T.LEISURE if k >= 16 and k <= 20 else T.SERVICE
		check("« %s » mène au bon outil, Gestion fermée" % ch.SOLUTIONS[id][1], b != null and not ge.visible_now() and g._tool == outil and g._svc_type == k, "%s outil %s service %s" % [b, g._tool, g._svc_type])
	ge.open()
	c.ouvrir("pb", "emploi")
	await images(2)
	await clic(bouton(c.fen, "Zoner des commerces"))
	check("le chômage propose de zoner", not ge.visible_now() and g._tool == T.COM)
	ge.open()
	c.choisir("crime")
	await images(2)
	await clic(bouton(c._volet, "Voir dans la ville"))
	check("la carte mène à la même vue dans la ville", not ge.visible_now() and g._view == 7, str(g._view))
	g._view = 0
	g.nommer_vue()
	g._update_view()
	g._set_tool(0)
	c.choisir("moral")
	ge.open()
	g._toast_t = 0.0
	g._show_toast("Un message de la ville")
	check("les messages de la ville se lisent aussi dans Gestion", c._message.visible and c._texte.text == "Un message de la ville")


# --- Réglages à l'essai -------------------------------------------------------------------

func _reglages() -> void:
	ge.open()
	c.aller_reglages()
	await images(3)
	var tax: Array = g._tax.duplicate()
	var vote: Array = g._tax_vote.duplicate()
	var bud: Dictionary = g._budget.duplicate()
	var net: float = g._monthly_flows()
	await clic(bouton(c.fen, "Augmenter : Logements"))
	await clic(bouton(c.fen, "Augmenter : Logements"))
	await clic(bouton(c.fen, "Baisser : Commissariat"))
	check("les boutons règlent un essai", c.fen._essai == {"t1": int(vote[1]) + 2, "b14": 90}, str(c.fen._essai))
	check("l'essai ne change rien à la ville", g._tax == tax and g._tax_vote == vote and g._budget == bud )
	net = g._monthly_flows()
	var dit: float = c.fen.effet_direct()
	check("calculer l'effet ne change rien non plus", g._tax == tax and g._tax_vote == vote and g._budget == bud and is_equal_approx(g._monthly_flows(), net), "%.1f %.1f" % [g._monthly_flows(), net])
	check("l'effet affiché est positif et écrit", dit > 0.0 and (c.fen.pied.get_node("Effet") as Label).text.begins_with("Effet direct : +"), "%.1f %s" % [dit, c.fen.pied.get_node("Effet").text])
	await clic(bouton(c.fen, "Appliquer"))
	check("« Appliquer » vote l'impôt et change le budget", int(g._tax_vote[1]) == int(vote[1]) + 2 and int(g._budget[14]) == 90 and c.fen._essai.is_empty(), "%s %s" % [g._tax_vote, g._budget[14]])
	g._tax[1] = g._tax_vote[1]   # le 1er du mois
	var apres: float = g._monthly_flows()
	g._tax[1] = tax[1]
	g._budget[14] = bud[14]
	var vrai: float = apres - g._monthly_flows()   # même ville, avec et sans les réglages
	g._tax_vote[1] = vote[1]
	c.fen._essai = {"t1": int(vote[1]) + 2, "b14": 90}
	dit = c.fen.effet_direct()   # à l'instant, sur la même ville : la population a pu bouger depuis l'essai
	c.fen._essai = {}
	check("l'effet annoncé est bien celui obtenu", absf(vrai - dit) < 1.0, "%.1f / %.1f (avant %.1f, après %.1f)" % [dit, vrai, net, apres])
	g._tax_vote[1] = int(vote[1]) + 2
	g._tax[1] = g._tax_vote[1]
	g._budget[14] = 90
	await clic(bouton(c.fen, "Augmenter : Bureaux"))
	await clic(bouton(c.fen, "Annuler"))
	check("« Annuler » efface l'essai", c.fen._essai.is_empty())
	g._tax[1] = tax[1]
	g._tax_vote = vote
	g._budget = bud
	g._monthly_flows()


# --- Dossiers détaillés -------------------------------------------------------------------

func _dossiers() -> void:
	ge.open()
	for i in range(1, ge.TABS.size()):
		ge._set_tab(i)
		await images(2)
		check("dossier « %s » : contenu présent" % ge.TABS[i], c.fen.montre("dossier") and ge._left.get_child_count() > 0 and ge._left.is_visible_in_tree())
	var lignes: Array = ge._blist.get_children().filter(func(b): return b is Button and b.visible)
	check("la liste des bâtiments montre les 60 premiers", lignes.size() == mini(60, g._bld.size()), str(lignes.size()))
	ge._set_bflt(6)
	await images(2)
	check("un filtre sans résultat le dit", ge._blist.get_children().filter(func(b): return b.visible and not b is Button).size() == 1 and ge._blist.get_children().filter(func(b): return b is Button and b.visible).is_empty())
	ge._set_bflt(0)
	ge._on_bq("commerce")
	await images(2)
	lignes = ge._blist.get_children().filter(func(b): return b is Button and b.visible)
	check("la recherche des bâtiments filtre la liste", not lignes.is_empty() and lignes.all(func(b): return g._bld[int(b.get_meta("bat"))].kind == g.Z_COM), str(lignes.size()))
	var id := int(lignes[0].get_meta("bat"))
	await clic(lignes[0])
	check("cliquer une ligne mène au bâtiment", not ge.visible_now() and g._ui._info_id == id, "%s %s" % [g._ui._info_id, id])
	g._ui.hide_info()
	ge._bq = ""
	ge.open()
	for k in ge.KPI_NAMES.size():
		ge._pick_kpi(k)
		await images(2)
		check("« %s » : fenêtre ouverte" % ge.KPI_NAMES[k], c.fen.visible and (c.fen.genre != "fait" or ge._aside.get_child_count() > 0))
	ge._set_tab(0)
	check("l'onglet 0 est la carte", not c.fen.visible and ge.visible_now())


# --- Épingles -----------------------------------------------------------------------------

func _epingles() -> void:
	ge.open()
	await images(3)
	c.choisir("argent")
	await images(2)
	var b = bloc("budget")
	await clic(b._ep)
	check("l'épingle garde le bloc sur la ville", c.epingles == ["moral", "caisse", "budget"] and b._ep.button_pressed, str(c.epingles))
	c.choisir("opinion")
	await images(2)
	await clic(bloc("opinion")._ep)
	check("trois blocs au plus : le plus ancien laisse sa place", c.epingles == ["caisse", "budget", "opinion"], str(c.epingles))
	ge.close()
	await images(4)
	await create_timer(1.6).timeout
	var ep = ge.epingles
	var vus: Array = ep._col.get_children().filter(func(x): return x.visible)
	check("les blocs épinglés sont sur l'écran de jeu", ep.is_visible_in_tree() and vus.map(func(x): return x.id) == ["caisse", "budget", "opinion"].slice(0, vus.size()) and vus.size() >= 2, str(vus.map(func(x): return x.id)))
	var bas: float = vus[-1].get_global_rect().end.y
	check("ils tiennent entre la pastille et les boutons du coin", vus[0].get_global_rect().position.y >= g._budget_button.get_global_rect().end.y - 1.0 and bas <= g._cadran._coins[1][0].get_global_rect().position.y, "%s %s" % [vus[0].get_global_rect(), bas])
	check("leur chiffre est celui du jeu", vus[0].boite.get_child(0).nombre.text == ch.ecrire("e", g._money) or vus[0].boite.get_child(0).nombre.text == ch.court(g._money) + "\u00a0€", vus[0].boite.get_child(0).nombre.text)
	g._missions.toggle_journal()
	await images(3)
	check("un panneau ouvert à droite prend leur place", not ep.visible)
	g._missions.toggle_journal()
	await images(3)
	check("ils reviennent ensuite", ep.visible)
	await clic(vus[0]._titre)
	await images(2)
	check("cliquer leur titre ouvre Gestion sur ce bloc", ge.visible_now() and c.fen.montre("bloc") and c.fen.quoi == "caisse", "%s %s" % [ge.visible_now(), c.fen.quoi])
	ge.close()
	await images(3)
	await clic(vus[0]._ep)
	await images(3)
	check("l'épingle se retire depuis la ville", not "caisse" in c.epingles and not ep._col.get_children().any(func(x): return x.id == "caisse" and x.visible), str(c.epingles))
	c.epingles = ["moral", "caisse"]
	c._garder()


# --- Sauvegardes --------------------------------------------------------------------------

func _sauvegarde() -> void:
	var d: Dictionary = JSON.parse_string(JSON.stringify(ge.save_data()))
	var hist: Array = ge._hist.duplicate(true)
	var series: Dictionary = ch.suivi.series.duplicate(true)
	var vols: float = ch.valeur("pertes")
	var gardes: int = ge.lieux.jours.size()
	ge.reset()
	check("une partie neuve repart sans histoire", ge._hist[0].is_empty() and ge.lieux.jours.is_empty() and ch.suivi.series.is_empty() and ch.serie("pop").size() == 1)
	ge.load_data(d)
	check("l'histoire sauvée revient entière", ge._hist.size() == hist.size() and ge._hist[0].size() == hist[0].size() and ch.suivi.series.keys() == series.keys()
		and series.keys().all(func(k): return ch.suivi.series[k] == series[k]))
	check("les jours passés du plan aussi", ge.lieux.jours.size() == gardes and gardes > 0, str(ge.lieux.jours.size()))
	check("une mesure de la seconde n'est pas gardée jour par jour", not ch.suivi.series.has("bouchons") and ch.serie("bouchons").size() == 1)
	ch.calculer()
	check("l'argent réel aussi", absf(ch.valeur("pertes") - vols) < 1.0, "%.1f %.1f" % [ch.valeur("pertes"), vols])
	ge.load_data({"hist": d.hist})
	check("une sauvegarde sans suivi ni lieux se charge", ge._hist[0].size() == hist[0].size() and ch.suivi.jour < 0 and ge.lieux.jours.is_empty())
	ge.open()
	c.choisir("moral")                  # une autre partie a pu laisser un volet sans grand chiffre
	await images(3)
	check("et la carte s'ouvre avec elle", ge.visible_now() and grand() != "")
	ge.close()
	var casse := d.duplicate(true)
	casse.suivi.d = "abc"
	casse.suivi.n[0] = 5
	casse.lieux = {"jours": [1, 2], "cles": ["moral"], "nq": 64, "d": "?", "ids": [], "nes": []}
	ge.load_data(casse)
	check("un suivi et des lieux abîmés sont ignorés, sans perdre le reste", ge.lieux.jours.is_empty() and ch.suivi.series.is_empty() and ge._hist[0].size() == hist[0].size())
	ge.load_data(d)


# --- Mouvements ---------------------------------------------------------------------------

func _mouvements() -> void:
	g._fx.reduce = false
	ge.open()
	await images(2)
	check("l'écran se découvre", ge._page.offset_transform_scale != Vector2.ONE or ge._page.material != null or ge._voile.modulate.a < 1.0)
	await create_timer(1.6).timeout
	check("ouverture finie : tout est en place", ge._page.offset_transform_scale == Vector2.ONE and ge._page.modulate.a == 1.0)
	check("la ville couverte n'est plus dessinée", root.disable_3d)
	c.choisir("argent")
	await create_timer(1.0).timeout
	check("changer de volet range tout", blocs() == c.VOLETS.argent[3] and c._volet.offset_transform_position == Vector2.ZERO and c._volet.modulate.a == 1.0)
	c.agrandir("caisse", bloc("caisse").get_global_rect())
	await images(3)
	check("le bloc agrandi part de sa place", c.fen.cadre.offset_transform_scale != Vector2.ONE)
	await create_timer(0.9).timeout
	check("et devient la fenêtre entière", c.fen.cadre.offset_transform_scale == Vector2.ONE and c.fen.cadre.modulate.a == 1.0)
	c.fen.fermer()
	await create_timer(0.8).timeout
	check("fermée, la fenêtre ne laisse rien", not c.fen.visible and not c.fen.has_meta("fantome"))
	c.choisir("moral")
	var police: Font = c._nom.get_theme_font("font")
	var liste: Vector2 = c._liste.size
	ge.close()
	check("fermer rend la main tout de suite, et la ville", not ge.visible_now() and not root.disable_3d)
	await images(3)
	check("la page qui s'efface garde ses polices et sa mise en page", c._liste.is_visible_in_tree() and c._nom.get_theme_font("font") == police and c._liste.size == liste, "%s → %s" % [liste, c._liste.size])
	ge.open()
	ge._tool(g.Tool.ROAD, 1)
	check("aller agir sur la ville : l'outil est prêt tout de suite", not ge.visible_now() and g._tool == g.Tool.ROAD)
	await create_timer(1.0).timeout
	check("la plongée finie, tout est rangé", ge._page.get_parent() == ge._root and ge._page.offset_transform_scale == Vector2.ONE and ge._page.modulate.a == 1.0)
	g._set_tool(0)
