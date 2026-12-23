extends SceneTree
## Tableau de bord de Gestion, le « Cockpit » : de vrais clics sur les blocs, les fenêtres, la recherche,
## les réglages et les épingles ; chiffres comparés à ceux du jeu ; sauvegardes.
## godot --headless --path . -s res://outils/tests/test_cockpit.gd [parties]
## parties : chiffres organiser recherche solutions reglages dossiers epingles sauvegarde mouvements (toutes sinon).
## Doit finir par « TEST cockpit : N réussis, 0 échecs ».

const VilleRef := preload("res://outils/tests/ville_ref.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Briques := preload("res://bench/gestion/briques.gd")
const Blocs := preload("res://bench/gestion/blocs.gd")
const Courbe := preload("res://bench/gestion/courbe.gd")
var g
var ge                   # gestion.gd
var c                    # cockpit.gd
var ch                   # chiffres.gd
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


func bloc(id: String):
	for b in c.grille.blocs:
		if b.id == id:
			return b
	return null


func ordre() -> Array:
	return c.grille.blocs.map(func(b): return b.id)


func ligne(sous: Node, nom: String):
	for l in sous.find_children("*", "Button", true, false):
		if l is Briques.Ligne and l.is_visible_in_tree() and str(l.d.get("nom", "")).begins_with(nom):
			return l
	return null


func _initialize() -> void:
	Preferences.chemin = "user://test_cockpit.cfg"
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
	c = ge.cockpit
	ch = ge.ch
	for d in 9:   # neuf jours d'histoire, avec des vols connus
		g._last_day += 1
		if d > 0:
			g._ledger.post("sinistres", -700.0)
		ge.on_day()
	await images(5)
	var a := OS.get_cmdline_user_args()
	for p in ["chiffres", "organiser", "recherche", "solutions", "reglages", "dossiers", "epingles", "sauvegarde", "mouvements"]:
		if a.is_empty() or p in a:
			await call("_" + p)
			ge.close()
			g._fx.reduce = true
			await images(3)
	print("TEST cockpit : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


# --- Ouverture et chiffres ----------------------------------------------------------------

func _chiffres() -> void:
	g._set_speed(2.0)
	await touche(KEY_G)
	check("G ouvre Gestion et met la ville en pause", ge.visible_now() and g._sim_speed == 0.0, "%s %s" % [ge.visible_now(), g._sim_speed])
	check("le tableau « Essentiel » montre ses blocs", ordre() == Blocs.TABLEAUX.essentiel[1].map(func(x): return x[0]), str(ordre()))
	var grand = bloc("moral").boite.get_child(0)
	check("le moral affiché est celui du jeu", grand.nombre.text == "%d\u00a0%%" % roundi(g._avg_sat * 100.0), "%s / %.3f" % [grand.nombre.text, g._avg_sat])
	check("le chômage est le même dans le bloc et dans l'en-tête du jeu", absf(ch.valeur("chomage") - g._unemployment * 100.0) < 0.01)
	var vols: float = ch.valeur("pertes")
	check("« Vols et sinistres » : 700 € par jour donnent 21 000 € par mois", absf(vols + 21000.0) < 1.0, "%.1f" % vols)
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
	for x in bloc("moral").find_children("*", "Control", true, false):
		if x is Courbe.Trace:
			tr = x
	var r := tr.get_global_rect()
	await souris(r.position + r.size * Vector2(0.5, 0.5))
	var j: int = Courbe.reticule.jour
	check("survoler une courbe désigne un jour, commun à toutes", j >= 0 and Courbe.reticule.source == tr, str(j))
	await souris(Vector2(5, 5))
	check("la souris partie, plus aucun jour n'est désigné", Courbe.reticule.jour < 0)
	# Périodes et tableaux prêts.
	await clic(bouton(c, "7 jours"))
	check("« 7 jours » change la période de toutes les courbes", c.per == 7)
	await clic(bouton(c, "Argent"))
	check("« Argent » pose ses blocs", ordre() == Blocs.TABLEAUX.argent[1].map(func(x): return x[0]), str(ordre()))
	await clic(bouton(c, "Essentiel"))
	await clic(bouton(c, "30 jours"))
	# Carte : le sujet change sur place.
	await clic(bouton(bloc("carte"), "Eau"))
	check("un sujet de la carte se choisit d'un clic", c.calque == "eau", c.calque)
	await clic(bouton(bloc("carte"), "Satisfaction"))
	# Bloc agrandi, puis un chiffre, puis retour.
	await clic(bloc("moral")._titre)
	check("cliquer le titre agrandit le bloc", c.fen.montre("bloc") and c.fen.quoi == "moral")
	ge._refresh()
	var f = ligne(c.fen, "Habitants")
	check("la fenêtre donne tous les chiffres du thème", f != null and roundi(f.d.v) == roundi(g._pop), "%s / %s" % [f.d if f else null, g._pop])
	c.fen.defil.ensure_control_visible(f)
	await images(2)
	await clic(f)
	check("un chiffre s'explique d'un clic", c.fen.montre("fait") and c.fen.quoi == "pop", "%s %s" % [c.fen.genre, c.fen.quoi])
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


# --- Organiser ----------------------------------------------------------------------------

func _organiser() -> void:
	ge.open()
	await images(3)
	await clic(bouton(c, "Organiser"))
	check("« Organiser » montre les outils des blocs", c.edite and bloc("moral")._prise.is_visible_in_tree())
	var avant := ordre()
	var a: Vector2 = milieu(bloc("reseaux")._prise)
	await souris(a, true)
	await souris(a + Vector2(12, -12))
	await souris(milieu(bloc("priorites")))
	await souris(milieu(bloc(avant[1])) + Vector2(3, 0))
	await souris(milieu(bloc(avant[1])) + Vector2(3, 0), false)
	check("un bloc glissé prend la place de celui qu'il recouvre", ordre()[1] == "reseaux" and ordre().size() == avant.size(), "%s → %s" % [avant, ordre()])
	check("le tableau devient « Le mien », les tableaux prêts restent", c.tableau == "" and bouton(c, "Le mien") != null and Blocs.TABLEAUX.essentiel[1][1][0] == "priorites")
	await clic(bouton(bloc("moral"), "Changer la taille"))
	check("la taille change", bloc("moral").t == "g", bloc("moral").t)
	await clic(bouton(bloc("carte"), "Reculer"))
	check("les flèches déplacent aussi, sans souris", ordre()[1] == "carte", str(ordre()))
	c.defil.ensure_control_visible(bloc("loyers"))
	await images(2)
	await clic(bouton(bloc("loyers"), "Retirer"))
	c.defil.scroll_vertical = 0
	await images(2)
	check("un bloc se retire", bloc("loyers") == null and not c.composition().any(func(x): return x[0] == "loyers"))
	await clic(bouton(c, "Ajouter un bloc"))
	await images(4)
	var l = ligne(c.fen, "Délinquance par quartier")
	check("le catalogue propose les blocs absents", l != null and ligne(c.fen, "Moral des habitants") == null)
	await clic(l)
	await images(3)
	check("le bloc choisi s'ajoute à la fin", ordre()[-1] == "delinquance" and not c.fen.visible, str(ordre()))
	await touche(KEY_ESCAPE)
	check("Échap termine l'organisation sans fermer Gestion", not c.edite and ge.visible_now())
	var garde: Array = c.mien.duplicate(true)
	c.mien = []
	c.tableau = "essentiel"
	c._charger()
	check("la disposition est retrouvée au prochain lancement", c.mien == garde and c.tableau == "", str(c.mien))
	var cf := ConfigFile.new()
	cf.set_value("gestion", "blocs", [["moral", "s"], ["inconnu", "m"], "abîmé", ["caisse", "z"], ["moral", "g"]])
	cf.set_value("gestion", "tableau", "")
	cf.set_value("gestion", "epingles", ["moral", "inconnu"])
	cf.save(Preferences.chemin_gestion())
	c._charger()
	check("une disposition abîmée garde ce qui est juste", c.mien == [["moral", "s"]] and c.epingles == ["moral"], "%s %s" % [c.mien, c.epingles])
	c.mien = []
	c.epingles = ["moral", "caisse"]
	c.tableau = "essentiel"
	c._garder()
	c.poser_tableau(false)
	c.montrer_barre()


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
	c.calque = "crime"
	c.agrandir("carte")
	await images(2)
	await clic(bouton(c.fen, "Voir dans la ville"))
	check("la carte mène à la même vue dans la ville", not ge.visible_now() and g._view == 7, str(g._view))
	g._view = 0
	g.nommer_vue()
	g._update_view()
	g._set_tool(0)
	c.calque = "moral"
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
	check("l'onglet 0 est le tableau de bord", not c.fen.visible and ge.visible_now())


# --- Épingles -----------------------------------------------------------------------------

func _epingles() -> void:
	ge.open()
	await images(3)
	var b = bloc("budget")
	await clic(b._ep)
	check("l'épingle garde le bloc sur la ville", c.epingles == ["moral", "caisse", "budget"] and b._ep.button_pressed, str(c.epingles))
	await clic(bloc("emploi")._ep)
	check("trois blocs au plus : le plus ancien laisse sa place", c.epingles == ["caisse", "budget", "emploi"], str(c.epingles))
	ge.close()
	await images(4)
	await create_timer(1.6).timeout
	var ep = ge.epingles
	var vus: Array = ep._col.get_children().filter(func(x): return x.visible)
	check("les blocs épinglés sont sur l'écran de jeu", ep.is_visible_in_tree() and vus.map(func(x): return x.id) == ["caisse", "budget", "emploi"].slice(0, vus.size()) and vus.size() >= 2, str(vus.map(func(x): return x.id)))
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
	ge.reset()
	check("une partie neuve repart sans histoire", ge._hist[0].is_empty() and ch.suivi.series.is_empty() and ch.serie("pop").size() == 1)
	ge.load_data(d)
	check("l'histoire sauvée revient entière", ge._hist.size() == hist.size() and ge._hist[0].size() == hist[0].size() and ch.suivi.series.keys() == series.keys()
		and series.keys().all(func(k): return ch.suivi.series[k] == series[k]))
	check("une mesure de la seconde n'est pas gardée jour par jour", not ch.suivi.series.has("bouchons") and ch.serie("bouchons").size() == 1)
	ch.calculer()
	check("l'argent réel aussi", absf(ch.valeur("pertes") - vols) < 1.0, "%.1f %.1f" % [ch.valeur("pertes"), vols])
	ge.load_data({"hist": d.hist})
	check("une sauvegarde d'avant le Cockpit se charge", ge._hist[0].size() == hist[0].size() and ch.suivi.jour < 0)
	ge.open()
	await images(3)
	check("et le tableau s'ouvre avec elle", ge.visible_now() and bloc("budget").boite.get_child_count() > 0)
	ge.close()
	var casse := d.duplicate(true)
	casse.suivi.d = "abc"
	casse.suivi.n[0] = 5
	ge.load_data(casse)
	check("un suivi abîmé est ignoré, sans perdre le reste", ch.suivi.series.is_empty() and ge._hist[0].size() == hist[0].size())
	ge.load_data(d)


# --- Mouvements ---------------------------------------------------------------------------

func _mouvements() -> void:
	g._fx.reduce = false
	ge.open()
	await images(2)
	check("les blocs se posent un à un", c.grille.blocs.any(func(b): return b.modulate.a < 1.0))
	await create_timer(1.6).timeout
	check("ouverture finie : tout est en place", c.grille.blocs.all(func(b): return b.modulate.a == 1.0 and b.offset_transform_scale == Vector2.ONE and b.offset_transform_position == Vector2.ZERO))
	check("la ville couverte n'est plus dessinée", root.disable_3d)
	c.choisir_tableau("habitants")
	await create_timer(1.6).timeout
	check("changer de tableau range tout", ordre() == Blocs.TABLEAUX.habitants[1].map(func(x): return x[0]) and c.grille.get_child_count() == ordre().size() and c.grille.blocs.all(func(b): return b.offset_transform_position == Vector2.ZERO and b.modulate.a == 1.0), str(c.grille.get_child_count()))
	c.agrandir("moral", bloc("moral").get_global_rect())
	await images(3)
	check("le bloc agrandi part de sa place", c.fen.cadre.offset_transform_scale != Vector2.ONE)
	await create_timer(0.9).timeout
	check("et devient la fenêtre entière", c.fen.cadre.offset_transform_scale == Vector2.ONE and c.fen.cadre.modulate.a == 1.0)
	c.fen.fermer()
	await create_timer(0.8).timeout
	check("fermée, la fenêtre ne laisse rien", not c.fen.visible and not c.fen.has_meta("fantome"))
	c.choisir_tableau("essentiel")
	var police: Font = c._puces_per.get_child(0).get_theme_font("font")
	var rangee: Vector2 = c._puces_per.size
	ge.close()
	check("fermer rend la main tout de suite, et la ville", not ge.visible_now() and not root.disable_3d)
	await images(3)
	check("la page qui s'efface garde ses polices et sa mise en page", c._puces_per.is_visible_in_tree() and c._puces_per.get_child(0).get_theme_font("font") == police and c._puces_per.size == rangee, "%s → %s" % [rangee, c._puces_per.size])
	ge.open()
	ge._tool(g.Tool.ROAD, 1)
	check("aller agir sur la ville : l'outil est prêt tout de suite", not ge.visible_now() and g._tool == g.Tool.ROAD)
	await create_timer(1.0).timeout
	check("la plongée finie, tout est rangé", ge._page.get_parent() == ge._root and ge._page.offset_transform_scale == Vector2.ONE and ge._page.modulate.a == 1.0)
	g._set_tool(0)
