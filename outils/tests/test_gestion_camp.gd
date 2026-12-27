extends "res://outils/tests/test_age1.gd"
## Gestion du camp, en « Carte vivante » : de vrais clics et de vraies touches ; chiffres comparés à ceux
## du jeu ; un jour passé ; sauvegarde. En quatre parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_gestion_camp.gd -- ecran|lieux|agir|jours
## Sans nom : toutes, l'une après l'autre. Écrit dans user://essai_gestion_camp_*.json.

const Briques := preload("res://bench/gestion/briques.gd")
const PlanCamp := preload("res://bench/ages/plan_camp.gd")
const Lieux := preload("res://bench/gestion/memoire_lieux.gd")

var ge                    # gestion_camp.gd


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["ecran", "lieux", "agir", "jours"]
	Fichier.chemin = "user://essai_gestion_camp_%s.json" % parties[0]
	Preferences.chemin = "user://essai_gestion_camp.cfg"
	for p in parties:
		print("--- ", p)
		await _nouveau()
		c.pause = false
		await call("_" + p)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _noter() -> void:
	super()
	ge = c.gestion


func appui(n: Control) -> void:
	await images(2)
	if ge._defil and ge._defil.is_ancestor_of(n):
		ge._defil.ensure_control_visible(n)
		await images(2)
	await clic(n.get_global_rect().get_center())


func bouton_de(sous: Node, texte: String) -> Button:
	for b in sous.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and (b.text.begins_with(texte) or b.accessibility_name.begins_with(texte)):
			return b
	return null


func ligne(sous: Node, nom: String):
	for l in sous.find_children("*", "Button", true, false):
		if l is Briques.Ligne and l.is_visible_in_tree() and str(l.d.get("nom", "")).begins_with(nom):
			return l
	return null


func grand() -> String:
	for n in ge._volet.get_children():
		if n is Briques.Grand:
			return n.nombre.text
	return ""


func titre() -> String:
	for n in ge._volet.get_children():
		if n is Briques.Tete:
			return n._titre.text
	return ""


## Point de l'écran où ce point du sol se voit sur le plan.
func sur_le_plan(p: Vector2, haut := 0.0) -> Vector2:
	return ge.plan.get_global_rect().position + ge.plan._ecran(p.x, p.y, haut)


## Une personne et un trajet connus, sans attendre qu'elle marche.
func au_travail(n: int, genre: String) -> void:
	c.gens.recolter([g[n]], proche(genre))


# --- L'écran ---------------------------------------------------------------------------------------

func _ecran() -> void:
	au_travail(0, "baies")
	au_travail(1, "arbre")
	riche(120)
	check("un bouton « Gestion » est sur l'écran de jeu", c.hud._b_gestion.is_visible_in_tree() and root.get_visible_rect().encloses(c.hud._b_gestion.get_global_rect()))
	await appui(c.hud._b_gestion)
	check("il ouvre Gestion et arrête le temps", ge.ouverte() and c.pause and c.arrete())
	await images(3)
	var calques: Array = PlanCamp.CALQUES.keys().filter(func(k): return k != "zones")
	check("la liste montre dix informations, sans les zones avant l'Âge III", ligne(ge._liste, "Zones") == null and calques.all(func(k): return ligne(ge._liste, PlanCamp.CALQUES[k].nom) != null) and ligne(ge._liste, "Évolutions") != null and ligne(ge._liste, "Vers l'Âge II") != null)
	var attendu := {"ouvrage": 6, "logement": 0, "nourriture": 120, "bois": 120, "pierre": 120, "betes": 0, "champs": 0}
	var faux := []
	for k in calques:
		await appui(ligne(ge._liste, PlanCamp.CALQUES[k].nom))
		if ge.calque != k or ge._titre_plan.text != PlanCamp.CALQUES[k].nom or titre() != PlanCamp.CALQUES[k].nom or ge.plan.calque != k or (attendu.has(k) and grand() != str(attendu[k])):
			faux.append([k, ge.calque, ge._titre_plan.text, titre(), grand()])
	check("chaque ligne colore le plan et ouvre son volet, avec le bon chiffre", faux.is_empty(), str(faux))
	await appui(ligne(ge._liste, "Évolutions"))
	check("une ligne sans lieu garde les couleurs du plan", ge.calque == "champs" and titre() == "Évolutions" and grand() == "0")
	var t: Array = ge.trajet(g[0])
	var d: Array = v.depot(c.monde.gisements[int(g[0].ordre.g)].pos, "baies")
	check("le chemin du dépôt est celui que marche la personne", t.size() == 3 and absf(t[0] - c.monde.gisements[int(g[0].ordre.g)].pos.distance_to(d[1])) < 0.01, str(t))
	check("la moyenne aussi", absf(ge.distance_moyenne() - (t[0] + ge.trajet(g[1])[0]) * 0.5) < 0.01)
	check("sans récolte, pas de trajet", ge.trajet(g[5]).is_empty())
	# Le temps, depuis l'en-tête.
	await appui(ge._temps[2.0])
	check("×2 relance le temps sans fermer Gestion", ge.ouverte() and not c.arrete() and c.vitesse == 2.0)
	var avant: float = c._time
	await images(10)
	check("le camp vit pendant qu'on regarde", c._time > avant)
	await touche(KEY_P)
	check("P l'arrête", c.pause)
	await touche(KEY_F1)
	check("F1 le relance en ×1", not c.pause and c.vitesse == 1.0)
	await touche(KEY_ESCAPE)
	check("Échap ferme ; la vitesse choisie reste", not ge.ouverte() and not c.pause and not root.disable_3d)
	c.pause = true
	await touche(KEY_G)
	check("G ouvre", ge.ouverte())
	await touche(KEY_G)
	check("G ferme, et le jeu reste arrêté s'il l'était", not ge.ouverte() and c.pause)
	c.pause = false
	await touche(KEY_G)
	await appui(bouton_de(ge, "Fermer Gestion"))
	check("la croix ferme et rend le temps d'avant", not ge.ouverte() and not c.pause)
	# Derrière cet écran, les ordres ne passent pas.
	await touche(KEY_G)
	c.commandes.choisir([])
	await touche(KEY_PERIOD)
	await clic(Vector2(960, 420), MOUSE_BUTTON_RIGHT)
	check("les raccourcis du camp ne passent pas à travers", c.commandes.choix.is_empty())
	c._fx.reduce = false
	ge.fermer()
	ge.ouvrir()
	await create_timer(1.4).timeout
	check("ouverte, elle tient tout l'écran et repose la carte graphique", ge.offset_transform_scale == Vector2.ONE and ge.modulate.a == 1.0 and root.disable_3d)
	ge.fermer()
	check("fermée, le camp se redessine", not root.disable_3d and not ge.ouverte())
	await create_timer(1.0).timeout
	check("et rien ne reste devant lui", ge.get_parent() == ge._hote and not ge._hote.visible and not c.hud.fenetre_ouverte())
	c._fx.reduce = true


# --- Lieux, bâtiments, personnes --------------------------------------------------------------------

func _lieux() -> void:
	riche()
	savoir(["A1", "A3", "A4"])
	var hutte: Dictionary = v.fonder("hutte", endroit("hutte", c.monde.site, 14.0))
	v.routes.desservir(hutte)
	v.batir(hutte, 1, 1000.0)
	au_travail(0, "pierre")
	await touche(KEY_G)
	await images(3)
	var l: Dictionary = ge.par_lieu()
	var pl = ge.plan
	var somme := func(k: String) -> float:
		var s := 0.0
		for x in l[k]:
			s += 0.0 if is_nan(x) else x
		return s
	check("les lieux comptent toutes les personnes et tous les bâtiments", somme.call("gens") == 8.0 and somme.call("bati") == 2.0 and somme.call("logement") == 16.0 and somme.call("ouvrage") == 7.0, "%s %s %s" % [somme.call("gens"), somme.call("bati"), somme.call("logement")])
	var bois := 0
	for x in c.monde.gisements.values():
		if x.genre == "arbre":
			bois += x.reste
	check("et tout le bois de la carte", absf(somme.call("bois") - bois) < 1.0, "%s %d" % [somme.call("bois"), bois])
	var q: int = pl.quartier_en(c.monde.site)
	check("la tente est au milieu de son lieu", pl.nom_lieu(q) == "Autour de la tente" and (pl._coin(q) + Vector2.ONE * PlanCamp.LIEU * 0.5).distance_to(c.monde.site) < 0.1)
	check("les lieux se nomment par leur direction et leur distance", pl.nom_lieu(pl.quartier_en(c.monde.site + Vector2(60, 0))) != pl.nom_lieu(pl.quartier_en(c.monde.site - Vector2(60, 0))), pl.nom_lieu(pl.quartier_en(c.monde.site + Vector2(60, 0))))
	# Du lieu au bâtiment, à la personne.
	var p := sur_le_plan(hutte.pos, 1.0)
	await clic(p)
	check("un clic sur un bâtiment ouvre d'abord son lieu", ge.quartier == pl.quartier_en(hutte.pos) and ge.objet < 0 and titre() == pl.nom_lieu(ge.quartier), "%d %d %s" % [ge.quartier, ge.objet, titre()])
	check("le lieu liste ses bâtiments et ses personnes", ligne(ge._volet, "Hutte") != null)
	await clic(p)
	check("un second clic ouvre le bâtiment", ge.objet == hutte.n and titre() == Age.BATS.hutte.nom, "%d %s" % [ge.objet, titre()])
	await touche(KEY_ESCAPE)
	check("Échap remonte d'un cran", ge.objet < 0 and ge.quartier >= 0)
	await touche(KEY_ESCAPE)
	check("puis au camp entier", ge.quartier < 0 and ge.ouverte())
	await appui(ligne(ge._liste, "Sans ouvrage"))
	ge.voir_objet(PlanCamp.PERSONNE + g[3].n)
	await images(2)
	check("le volet d'une personne dit ce qu'elle fait", titre() == g[3].nom)
	await appui(bouton_de(ge._volet, "Choisir cette personne"))
	check("la choisir ferme Gestion et la sélectionne", not ge.ouverte() and c.commandes.choix == [g[3]])
	await touche(KEY_G)
	ge.voir_objet(hutte.n)
	await images(2)
	await appui(bouton_de(ge._volet, "Aller voir ce bâtiment"))
	check("aller voir un bâtiment le montre et le choisit", not ge.ouverte() and c.commandes.objet.get("n", -1) == hutte.n and c.vise_but.distance_to(hutte.pos) < 1.0, "%s %s" % [c.commandes.objet, c.vise_but])
	await touche(KEY_G)
	var z: float = ge.plan.zoom
	await appui(bouton_de(ge._zone, "Rapprocher"))
	check("le bouton + agrandit le plan", ge.plan.zoom > z)
	# Une personne est toujours cliquable, même dans son lieu déjà ouvert.
	ge.voir_quartier(pl.quartier_en(g[4].pos))
	await images(2)
	var o: int = ge.plan._trouver((ge.plan._ecran(g[4].pos.x, g[4].pos.y, 1.0) - ge.plan._fond.position) / ge.plan._fond.scale.x)
	check("les personnes se touchent sur le plan", o >= 0 and ge.plan.objet_en(o) >= PlanCamp.PERSONNE, str(o))


# --- Agir depuis Gestion ----------------------------------------------------------------------------

func _agir() -> void:
	riche()
	au_travail(0, "baies")
	await touche(KEY_G)
	await appui(ligne(ge._liste, "Sans ouvrage"))
	await appui(bouton_de(ge._volet, "Choisir les personnes sans ouvrage"))
	check("choisir ceux qui attendent : ils sont sélectionnés, Gestion fermée", not ge.ouverte() and c.commandes.choix.size() == 7, str(c.commandes.choix.size()))
	c.commandes.choisir([])
	# Bâtir ce qui manque.
	await touche(KEY_G)
	await appui(ligne(ge._liste, "Places pour dormir"))
	check("sans la bonne évolution, le volet dit laquelle il faut", bouton_de(ge._volet, "Bâtir") == null and bouton_de(ge._volet, "Voir les évolutions") != null)
	savoir(["A1", "A3"])
	ge.montrer()
	var libres: Array = ge.BATIR.logement.filter(func(t): return v.verrou(t) == "")
	check("une fois permis, il propose de bâtir", libres.size() > 0 and bouton_de(ge._volet, "Bâtir") != null, str(libres))
	await appui(bouton_de(ge._volet, "Bâtir"))
	check("le bouton ferme Gestion et tient le bâtiment au bout de la souris, avec des bras", not ge.ouverte() and c.commandes.pose == libres[0] and c.commandes.choix.size() > 0, "%s %d" % [c.commandes.pose, c.commandes.choix.size()])
	await touche(KEY_ESCAPE)
	for r in c.gens.stock:
		c.gens.stock[r] = 0
	await touche(KEY_G)
	check("sans de quoi payer, aucun bouton pour bâtir", bouton_de(ge._volet, "Bâtir") == null)
	riche()
	# Rechercher.
	await appui(ligne(ge._liste, "Évolutions"))
	check("les évolutions acquises sont comptées", grand() == "2" and ligne(ge._liste, "Évolutions").d.val == "2 / 19", "%s %s" % [grand(), ligne(ge._liste, "Évolutions").d.val])
	var b := bouton_de(ge._volet, "Rechercher")
	check("on peut lancer une recherche d'ici", b != null)
	await appui(b)
	var en_cours: Array = Age.EVOS.keys().filter(func(x): return v.en_recherche(x))
	check("elle est lancée et payée, Gestion reste ouverte", ge.ouverte() and en_cours.size() == 1 and c.gens.stock.values().any(func(n): return n < 550), str(en_cours))
	check("le volet montre son avancement", ligne(ge._volet, Age.EVOS[en_cours[0]][0]) != null)
	await appui(bouton_de(ge._volet, "Ouvrir l'arbre"))
	check("l'arbre de l'Âge I s'ouvre d'ici", not ge.ouverte() and c.hud.arbre.visible)
	c.hud.arbre.fermer()
	await images(3)
	# Passage à l'Âge II.
	await touche(KEY_G)
	await appui(ligne(ge._liste, "Vers l'Âge II"))
	var cond: Array = v.conditions()
	var remplies := int(cond[0].rempli) + int(cond[1].rempli) + int(cond[2].rempli) + int(cond[3].rempli or cond[4].rempli)
	check("les conditions de l'Âge II sont celles des règles", cond.size() == 5 and grand() == str(remplies) and cond.all(func(x): return x.texte != "") and ge._volet.find_children("*", "Button", true, false).filter(func(x): return x is Briques.Ligne).size() == 5, "%s %d" % [grand(), remplies])
	# Ce qui est rapporté.
	ge.ch.rapporte.nourriture = 0
	c.gens.stock.nourriture = v.plafond() - 15
	g[0].charge = 20
	g[0].porte = "baies"
	c.gens._vider(g[0])
	check("seul ce qui est vraiment gardé est compté", ge.ch.rapporte.nourriture == 15 and c.gens.stock.nourriture == v.plafond(), str(ge.ch.rapporte))
	ge.fermer()


# --- Jours passés et sauvegarde ----------------------------------------------------------------------

func _jours() -> void:
	riche(0)
	savoir(["A1", "A3", "A4"])
	au_travail(0, "baies")
	au_travail(1, "arbre")
	var j0: int = c.jour()
	var tenu := []
	var hutte := {}
	for k in 4:
		if k == 2:
			riche(300)
			hutte = v.fonder("hutte", endroit("hutte", c.monde.site, 14.0))
			v.routes.desservir(hutte)
			v.batir(hutte, 1, 1000.0)
		tenu.append([c.jour(), c.gens.stock.nourriture, v.logements()])
		c._time = (float(c.jour()) - c.start_time_of_day) * c.day_cycle_s - 0.05   # à la veille de minuit
		while c.jour() == tenu[-1][0]:
			await process_frame
		await images(2)
	check("la journée finie est gardée sans y penser", ge.ch.lieux.jours.map(func(x): return x[0]) == tenu.map(func(x): return x[0]), "%s %s" % [ge.ch.lieux.jours.map(func(x): return x[0]), tenu])
	check("avec ses chiffres", ge.ch.serie("nourriture").size() == 5 and absf(ge.ch.avant("nourriture", 2) - tenu[2][1]) <= 20.0, "%s %s" % [ge.ch.serie("nourriture"), tenu])
	await touche(KEY_G)
	await appui(ligne(ge._liste, "Places pour dormir"))
	var f: Control = ge.frise
	var x: Vector2 = f.get_global_rect().position + Vector2(f._x(j0), f.size.y * 0.5)
	await clic(x)
	check("tirer la frise revoit le premier jour", ge.vu == j0 and ge._frise_titre.text.begins_with("Vous revoyez") and grand() == "0", "%d %s %s" % [ge.vu, ge._frise_titre.text, grand()])
	check("la hutte n'y est pas encore", not ge.ch.lieux.debout(hutte.n, j0) and ge.ch.lieux.debout(hutte.n, j0 + 2) and ge.ch.lieux.debout(0, j0))
	check("les couchages de ce jour sont ceux de la tente", ge.valeurs("logement")[ge.plan.quartier_en(c.monde.site)] == 8.0)
	check("un jour passé ne propose pas d'agir", bouton_de(ge._volet, "Bâtir") == null and not ge.plan.libre)
	await appui(ge._frise_retour)
	check("« Revenir à aujourd'hui » revient", ge.vu == -1 and grand() == "8", grand())
	check("la frise montre ce qui a été bâti", ge.suivi().actes.any(func(a): return a[0] == j0 + 2 and "Hutte" in a[2]), str(ge.suivi().actes))
	ge.fermer()
	# Sauvegarde.
	var jours: Array = ge.ch.lieux.jours.duplicate(true)
	var serie: PackedFloat32Array = ge.ch.serie("nourriture").duplicate()
	Fichier.ecrire(c.etat())
	await ouvrir({"action": "reprendre"})
	_noter()
	check("la partie reprise retrouve ses jours passés", ge.ch.lieux.jours == jours and ge.ch.serie("nourriture") == serie, "%d %d" % [ge.ch.lieux.jours.size(), jours.size()])
	var d: Dictionary = c.etat()
	d.erase("gestion")
	Fichier.ecrire(d)
	await ouvrir({"action": "reprendre"})
	_noter()
	check("une partie d'avant Gestion s'ouvre, l'histoire repart d'aujourd'hui", ge.ch.lieux.jours.is_empty() and g.size() == 8)
	c._fx.reduce = true
	await touche(KEY_G)
	check("et Gestion s'ouvre", ge.ouverte() and grand() != "")
	ge.fermer()
	d.gestion = {"lieux": {"jours": "?", "cles": 3}, "hist": {"nourriture": "abîmé"}, "rapporte": 5}
	Fichier.ecrire(d)
	await ouvrir({"action": "reprendre"})
	_noter()
	check("une histoire abîmée est ignorée, le camp est là", ge.ch.lieux.jours.is_empty() and g.size() == 8)
