extends SceneTree
## Interface adaptable : à chaque taille d'écran et à chaque taille d'interface, tout ce qui est
## affiché tient dans l'écran (accueil et ses fenêtres, vue planète, ville et ses panneaux, camp).
## godot --headless --path . -s res://outils/tests/test_interface.gd [-- accueil|ville|gestion|planete|camp|zones|gestion_camp]
## Doit finir par « TEST interface : N réussis, 0 échecs ».

const Echelle := preload("res://bench/ui/echelle.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Parties := preload("res://bench/parties.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const VilleRef := preload("res://outils/tests/ville_ref.gd")
const ECRANS := [Vector2i(1024, 576), Vector2i(1024, 768), Vector2i(1280, 720), Vector2i(1280, 1024), Vector2i(1366, 768),
	Vector2i(1920, 1080), Vector2i(2560, 1080), Vector2i(2560, 1440), Vector2i(3840, 2160)]
const TOL := 2.5   # px

var ok := 0
var ko := 0
var journal := Journal.new()


## Les erreurs de script ne passent plus inaperçues : la suite d'une fonction arrêtée n'était pas regardée.
class Journal extends Logger:
	var erreurs: Array[String] = []
	func _log_error(_function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == Logger.ERROR_TYPE_SCRIPT:
			erreurs.append("%s:%d %s %s" % [file, line, code, rationale])


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	OS.add_logger(journal)
	Parties.dossier = "user://test_interface_parties/"
	Preferences.chemin = "user://test_interface.cfg"
	_echelle()
	if a.is_empty() or "accueil" in a:
		await _accueil()
	if a.is_empty() or "accueil_ages" in a:
		await _accueil_ages()
	if a.is_empty() or "ville" in a:
		await _ville()
	if a.is_empty() or "gestion" in a:
		await _gestion()
	if a.is_empty() or "planete" in a:
		await _planete()
	if a.is_empty() or "camp" in a:
		await _camp()
	if a.is_empty() or "zones" in a:
		await _zones()
	if a.is_empty() or "gestion_camp" in a:
		await _gestion_camp()
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("TEST interface : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _echelle() -> void:
	var petite := []
	var pas := []
	for e: Vector2i in ECRANS + [Vector2i(800, 600), Vector2i(3440, 1440)]:
		var avant := 0.0
		for c in Echelle.CHOIX:
			var f := Echelle.facteur(Vector2(e), c)
			var vue := Vector2(e) / f
			if vue.x < Echelle.VUE_MIN.x - 0.5 or vue.y < Echelle.VUE_MIN.y - 0.5:
				petite.append([e, c])
			if f < avant - 0.001:
				pas.append([e, c])
			avant = f
	check("la place ne descend jamais sous 1200 × 760", petite.is_empty(), str(petite))
	check("un choix plus grand n'est jamais plus petit", pas.is_empty(), str(pas))
	check("écran de 1080 lignes : le choix du joueur s'applique en entier",
		is_equal_approx(Echelle.facteur(Vector2(1920, 1080), 1.2) / Echelle.facteur(Vector2(1920, 1080), 1.0), 1.2))


## Tout ce qui se voit sous n et sort de l'écran (ou de la largeur de sa zone de défilement).
func dehors(n: Node, out: Array) -> void:
	if n is Control:
		if not n.is_visible_in_tree():
			return
		if _compte(n):
			var r: Rect2 = n.get_global_rect()
			var cadre := root.get_visible_rect()
			var p := n.get_parent()
			var defile := false
			while p is Control:
				if p is ScrollContainer:
					var s: Rect2 = p.get_global_rect()
					if p.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
						cadre.position.x = maxf(cadre.position.x, s.position.x)
						cadre.end.x = minf(cadre.end.x, s.end.x)
					else:
						defile = true
					cadre.position.y = -1e6
					cadre.end.y = 1e6
				p = p.get_parent()
			var bas := r.end.y > cadre.end.y + TOL or r.position.y < cadre.position.y - TOL
			var cote := not defile and (r.end.x > cadre.end.x + TOL or r.position.x < cadre.position.x - TOL)
			if bas or cote:
				out.append("%s « %s » %s" % [n.get_class(), str(n.text).left(28) if "text" in n else str(n.name), Rect2i(r)])
				return
	elif n is CanvasLayer and not n.visible:
		return
	for c in n.get_children():
		dehors(c, out)


func _compte(c: Control) -> bool:
	if c.size.x < 1.0 or c.size.y < 1.0 or c.modulate.a < 0.02:
		return false
	return c is BaseButton or c is PanelContainer or c is LineEdit or c is ProgressBar or (c is Label and c.text != "")


## Montre un écran à toutes les tailles. montrer : prépare l'écran (une fois) ; suivre : après
## chaque changement de taille ; encore : autres fautes, à ajouter à la liste qu'il reçoit.
func tailles(nom: String, sous: Node, ecrans := ECRANS, suivre := Callable(), encore := Callable()) -> void:
	var fautes := []
	for e: Vector2i in ecrans:
		root.size = e
		for c in Echelle.CHOIX:
			Echelle.appliquer(root, c)
			for k in 2:
				await process_frame
			if suivre.is_valid():
				suivre.call()
			for k in 3:
				await process_frame
			var out := []
			if not is_equal_approx(root.content_scale_factor, Echelle.facteur(Vector2(e), c)):
				out.append("échelle %.3f au lieu de %.3f" % [root.content_scale_factor, Echelle.facteur(Vector2(e), c)])
			dehors(sous, out)
			if encore.is_valid():
				encore.call(out)
			if not out.is_empty():
				fautes.append("%d×%d (%s) : %s" % [e.x, e.y, c, ", ".join(out.slice(0, 3))])
	check(nom, fautes.is_empty(), "" if fautes.is_empty() else "%d cas :\n      %s" % [fautes.size(), "\n      ".join(fautes.slice(0, 5))])


func _accueil() -> void:
	var Accueil := load("res://bench/accueil/accueil.gd")
	Accueil.decor_actif = false
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	for k in 3:
		await process_frame
	var m = current_scene.menu
	m.fx.reduce = true
	await create_timer(1.2).timeout   # fin de l'entrée en scène
	await tailles("accueil", m)
	m.nouvelle.ouvrir()
	await tailles("nouvelle partie : système", m.nouvelle)
	m.nouvelle.avancer()
	await tailles("nouvelle partie : difficulté", m.nouvelle)
	m.nouvelle.fermer()
	m.charger.ouvrir()
	await tailles("charger une partie", m.charger)
	m.charger.fermer()
	m.credits.ouvrir()
	await tailles("crédits", m.credits)
	m.credits.fermer()
	m.reglages.ouvrir()
	for o in m.reglages.ONGLETS:
		m.reglages.montrer(o)
		await tailles("paramètres : " + str(o), m.reglages, [ECRANS[0], ECRANS[1], ECRANS[5], ECRANS[8]])
	m.reglages.fermer()
	m.confirmation.demander("Supprimer la partie ?", "Toutes ses villes seront effacées. Cette action est définitive.", "Supprimer", func(): pass)
	await tailles("confirmation", m.confirmation, [ECRANS[0], ECRANS[1], ECRANS[5]])
	m.confirmation.fermer()
	current_scene.queue_free()
	for k in 3:
		await process_frame


## L'accueil prend le décor de la dernière partie : chaque mise en page, à toutes les tailles.
func _accueil_ages() -> void:
	var Accueil := load("res://bench/accueil/accueil.gd")
	var Camp := load("res://bench/ages/sauvegarde.gd")
	Accueil.decor_actif = false
	Camp.chemin = "user://test_interface_age.json"
	for age in [2, 3]:
		var gens := []
		gens.resize(320)
		gens.fill({})
		var f := FileAccess.open(Camp.chemin, FileAccess.WRITE)
		f.store_string(JSON.stringify({"version": Camp.VERSION, "jour": 1000, "graine": 1, "temps": 0.0, "stock": {}, "ressources": [], "animaux": [], "village": {"age": age}, "gens": gens}))
		f.close()
		change_scene_to_file("res://bench/accueil/accueil.tscn")
		for k in 3:
			await process_frame
		var m = current_scene.menu
		m.fx.reduce = true
		await create_timer(1.2).timeout
		check("accueil de l'Âge %d : celui de la partie" % age, m.age_en_cours() == age)
		await tailles("accueil de l'Âge %d" % age, m, ECRANS, Callable(), func(out): _sans_chevauchement(m, out))
		current_scene.queue_free()
		for k in 3:
			await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Camp.chemin))


## Aucun texte ni bouton sur un autre ; le haut et le bas d'une ligne de texte sont vides.
func _sans_chevauchement(n: Node, out: Array) -> void:
	var l: Array = n.find_children("*", "Control", true, false).filter(func(x): return x.is_visible_in_tree() and _compte(x) and (x is BaseButton or (x is Label and not x.get_parent() is BaseButton)))
	var encre := func(x: Control) -> Rect2:
		var r := x.get_global_rect()
		return r.grow_individual(-2.0, -r.size.y * 0.1, -2.0, -r.size.y * 0.1)
	for i in l.size():
		for j in range(i + 1, l.size()):
			if not l[i].is_ancestor_of(l[j]) and not l[j].is_ancestor_of(l[i]) and encre.call(l[i]).intersects(encre.call(l[j])):
				out.append("« %s » sur « %s » %s %s" % [str(l[i].text).left(24), str(l[j].text).left(24), Rect2i(l[i].get_global_rect()), Rect2i(l[j].get_global_rect())])


func _ouvrir_ville() -> Node:
	root.size = Vector2i(1920, 1080)
	var g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while not g._booted:
		await process_frame
	await VilleRef.build(g)
	g._set_speed(0.0)
	g._fx.reduce = true
	return g


func _ville() -> void:
	var g = await _ouvrir_ville()
	await _anime(g)
	var T = g.Tool
	var courts := [ECRANS[0], ECRANS[1], ECRANS[3], ECRANS[5], ECRANS[6]]
	var hud = g._hud_root
	await tailles("ville : barres et colonne", hud)
	for t in [T.ROAD, T.RES, T.SERVICE, T.LEISURE, T.BUSLINE, T.DEFENSE]:
		g._set_tool(t)
		await tailles("ville : outil " + g.TOOL_NAMES[t], hud, courts, Callable(), _options_libres.bind(g, t))
	g._set_tool(T.CAMERA)
	g._toggle_view_menu()
	await tailles("ville : menu des vues", hud, courts)
	g._view_menu.visible = false
	g._meteo_button.pressed.emit()
	await tailles("ville : météo", hud, courts)
	g._meteo_menu.visible = false
	var ui = g._ui
	ui.open_pause()
	await tailles("ville : pause", ui._pause, courts)
	ui.close_pause(true)
	var id: int = g._bld.keys()[0]
	for i in g._bld:   # la fiche la plus longue : un immeuble habité
		if int(g._bld[i].kind) == g.Z_RES:
			id = i
			break
	ui.show_info(id)
	await tailles("ville : fiche d'un bâtiment", ui._info, courts, Callable(), _fiche_libre.bind(g))
	ui._info._deplier()
	await tailles("ville : fiche dépliée", ui._info, courts, Callable(), _fiche_libre.bind(g))
	ui._info._deplier()
	g._set_tool(T.ROAD)
	check("choisir un outil à options ferme la fiche", not ui._info.visible and g._sub_rows[T.ROAD].visible)
	ui.show_info(id)
	check("ouvrir une fiche ferme les options d'outil", ui._info.visible and not g._sub_rows[T.ROAD].visible and g._tool == T.CAMERA)
	ui.hide_info()
	ui.toggle_advice()
	await tailles("ville : conseils", ui._advice, courts)
	ui._advice.visible = false
	ui.enter_flanerie()
	await tailles("ville : flânerie", ui._flan_bar, courts)
	ui.exit_flanerie()
	var mi = g._missions
	mi.toggle_missions()
	await tailles("ville : missions", mi._root, courts)
	mi.toggle_journal()
	await tailles("ville : journal", mi._root, courts)
	mi._jr_panel.visible = false
	mi._dilemma = {"title": "Un grand projet pour la ville", "text": "Un promoteur propose de bâtir un centre commercial à la place du vieux marché couvert. Les commerçants protestent, les riverains hésitent.",
		"a": ["Accepter le projet : des emplois et une recette immédiate, contre l'avis des commerçants du quartier.", {"money": 40000, "mood": -0.04}],
		"b": ["Garder le marché : la ville paie la rénovation du bâtiment et garde ses commerçants.", {"money": -15000, "mood": 0.05}]}
	mi._show_dilemma()
	await tailles("ville : décision du maire", mi._root, courts)
	mi._dl_shade.visible = false
	mi._dilemma = {}
	ui.start_tutorial()
	await tailles("ville : tutoriel", ui._tutorial, [ECRANS[0], ECRANS[5]])
	ui.stop_tutorial()
	g.queue_free()
	for k in 3:
		await process_frame


## Les options d'un outil ne se couvrent pas entre elles, ni la planète, ni un coin.
func _options_libres(out: Array, g, t: int) -> void:
	var rects := []
	for b: Control in g._sub_rows[t].get_children():
		rects.append(b.get_global_rect().grow(-1.0))
	var coins := []
	for c in g._cadran._coins:
		coins.append(c[0].get_global_rect())
	for i in rects.size():
		for j in i:
			if rects[i].intersects(rects[j]):
				out.append("options %d et %d l'une sur l'autre" % [j, i])
		for c in coins:
			if rects[i].intersects(c):
				out.append("option %d sur un coin" % i)
	if not _hors_planete(g, g._sub_rows[t]):
		out.append("une option couvre la planète")


func _fiche_libre(out: Array, g) -> void:
	var r: Rect2 = g._ui._info.get_global_rect().grow(-1.0)
	for c in g._cadran._coins + g._haut.map(func(p): return [p]):
		if r.intersects(c[0].get_global_rect()):
			out.append("fiche %s sur %s" % [Rect2i(r), Rect2i(c[0].get_global_rect())])
	if not _hors_planete(g, g._ui._info):
		out.append("la fiche couvre la planète")


## Avec les animations : chaque panneau finit à sa place, sans couvrir les barres. À faire en
## premier : c'est au tout premier affichage qu'un panneau change de hauteur en glissant.
func _anime(g) -> void:
	root.size = Vector2i(1366, 768)
	Echelle.appliquer(root, 1.4)
	g._fx.reduce = false
	var ui = g._ui
	var fautes := []
	var panneaux := {
		"service": [func(): g._set_tool(g.Tool.SERVICE), g._sub_rows[g.Tool.SERVICE]],
		"route": [func(): g._set_tool(g.Tool.ROAD), g._sub_rows[g.Tool.ROAD]],
		"fiche": [func(): g._set_tool(g.Tool.CAMERA); ui.show_info(g._bld.keys()[0]), ui._info],
		"conseils": [func(): ui.hide_info(); ui.toggle_advice(), ui._advice],
		"missions": [func(): ui._advice.visible = false; g._missions.toggle_missions(), g._missions._mis_panel]}
	for nom in panneaux:
		panneaux[nom][0].call()
		await create_timer(0.6).timeout
		var p: Control = panneaux[nom][1]
		var r := p.get_global_rect()
		var ok_ := p.is_visible_in_tree() and root.get_visible_rect().encloses(r) and _hors_planete(g, p) \
			and p.modulate.a > 0.99 and p.offset_transform_position.is_zero_approx()
		if not ok_:
			fautes.append("%s %s, planète à %.0f" % [nom, r, g._cadran.bord(r.position.x, r.end.x)])
	check("avec les animations, les panneaux finissent à leur place", fautes.is_empty(), str(fautes))
	g._fx.reduce = true
	g._missions._mis_panel.visible = false


## La Terre, devant une ville fondée en Corse : c'est là qu'il y a le plus de textes.
func _planete() -> void:
	const Registre := preload("res://bench/planete/planete_registre.gd")
	var sol := [2000000, 8]
	var c := Vector3i(4, 152, 249)
	Registre.racine = "user://test_interface_planetes/"
	Registre.noter_ville(sol[0], sol[1], c.x, c.y, c.z, {"nom": "Baie-Claire", "pop": 4432, "argent": 8771955, "jour": 14, "taille": 64, "date_jeu": "lundi 15 janvier, 08 h",
		"saved_unix": 1798005159, "commerce_villes": 0, "echanges": {"biens": 0, "eau": 0, "elec": 0, "emplois": 5379.0, "nourriture": 0.0}}, {}, {}, {"systeme": sol, "genre": ""})
	FileAccess.open(Registre.chemin_ville(sol[0], sol[1], c.x, c.y, c.z), FileAccess.WRITE).store_string("{}")   # la fiche suffit ici
	preload("res://bench/planete/planete_lien.gd").demande = {"action": "planete", "graine": sol[0], "niveau": sol[1],
		"face": c.x, "x": c.y, "y": c.z, "systeme": sol}
	var p = load("res://bench/planete/planete.tscn").instantiate()
	root.add_child(p)
	while not p.is_processing():
		await process_frame
	for k in 20:
		await process_frame
	check("la fiche de la ville est ouverte", p._panneau.visible and p._p_ville.get("nom", "") == "Baie-Claire", str(p._p_ville.get("nom", "")))
	await tailles("planète : textes, liste et fiche de la ville", p._hud)
	_sans_croisement("liste des astres et fiche du carré", p._liste_boite, p._panneau)
	_sans_croisement("liste des astres et aide du bas", p._liste_boite, p._aide)
	p._pause.ouvrir()
	await tailles("planète : pause", p._pause)
	p._pause.fermer()
	p.voir_ensemble()
	for k in 5:
		await process_frame
	await tailles("planète : vue d'ensemble", p._hud, [ECRANS[0], ECRANS[3], ECRANS[5]])
	p.queue_free()
	Registre.racine = Parties.AVANT


func _ouvrir_camp() -> Node:
	root.size = Vector2i(1920, 1080)
	load("res://bench/ages/sauvegarde.gd").chemin = "user://test_interface_camp.json"
	load("res://bench/planete/planete_lien.gd").demande = {"action": "nouveau", "graine": 4242, "dresse": true}
	change_scene_to_file("res://bench/ages/camp.tscn")
	for k in 3:
		await process_frame
	var c = current_scene
	while not c._booted:
		await process_frame
	c.pause = true
	c._fx.reduce = true
	await create_timer(0.8).timeout
	for e in ["A1", "A2", "A3", "A4", "B1", "B2", "C1", "C2"]:
		c.village.acquis[e] = true
	for r in c.gens.stock:
		c.gens.stock[r] = 9999   # les nombres les plus longs
	return c


## Rien ne se recouvre entre les pastilles du haut, la petite carte, les coins et les options.
func _camp_libre(c, out: Array) -> void:
	var l := []
	for p in c.hud._pilules:
		l.append(["pastille", p])
	l.append(["petite carte", c.hud._cadre_carte])
	for x in c.hud.cadran._coins:
		for b in x:
			l.append(["coin", b])
	for e in c.hud.ordres.cases:
		l.append(["option", e.bouton])
	l = l.filter(func(x): return x[1].is_visible_in_tree() and x[1].modulate.a > 0.02)
	for i in l.size():
		for j in range(i + 1, l.size()):
			if (l[i][0] != l[j][0] or l[i][0] == "pastille") and l[i][1].get_global_rect().grow(-2.0).intersects(l[j][1].get_global_rect().grow(-2.0)):
				out.append("%s sur %s %s %s" % [l[i][0], l[j][0], l[i][1].get_global_rect(), l[j][1].get_global_rect()])


func _camp() -> void:
	var c = await _ouvrir_camp()
	var courts := [ECRANS[0], ECRANS[1], ECRANS[3], ECRANS[5], ECRANS[6]]
	await tailles("camp : écran de jeu", c.hud, ECRANS, Callable(), func(out): _camp_libre(c, out))
	c.commandes.choisir(c.gens.gens)
	c.hud.ordres.lettrer()
	await tailles("camp : bâtir", c.hud, courts, Callable(), func(out): _camp_libre(c, out))
	c.commandes.tente()
	await tailles("camp : la tente et ses recherches", c.hud, courts, Callable(), func(out): _camp_libre(c, out))
	c.commandes.choisir([c.gens.gens[0]])
	await tailles("camp : une personne", c.hud, courts, Callable(), func(out): _camp_libre(c, out))
	c.hud.ouvrir_arbre()
	await tailles("camp : arbre de l'Âge I", c.hud.arbre, courts)
	c.hud.arbre.fermer()
	for f in ["pause", "aide", "reglages"]:
		c.hud.get(f).ouvrir()
		await tailles("camp : " + f, c.hud.get(f), [ECRANS[0], ECRANS[1], ECRANS[5]])
		c.hud.get(f).fermer()
	c._fx.reduce = true
	c.village._passer()
	while c.passage == null:
		await process_frame
	while c.passage != null:
		await process_frame
	await tailles("village : ce qui a changé", c.hud.nouvel_age, courts)
	c.hud.nouvel_age.fermer()
	c.commandes.tente()
	for k in 3:   # ses trois pages
		await tailles("village : la maison communautaire, page %d" % (k + 1), c.hud, courts, Callable(), func(out): _camp_libre(c, out))
		c.hud.ordres.cases[-1].action.call()
	c.gestion.ouvrir("passage")
	await tailles("village, gestion : vers l'Âge III", c.gestion._hote, courts)
	c.gestion.fermer()
	c.village._passer()
	while c.passage == null:
		await process_frame
	while c.passage != null:
		await process_frame
	await tailles("cité : ce qui a changé", c.hud.nouvel_age, courts)
	c.hud.nouvel_age.fermer()
	c.commandes.tente()
	await tailles("cité : le centre administratif", c.hud, courts, Callable(), func(out): _camp_libre(c, out))
	c.hud.ordres._recherches = true
	await tailles("cité : les recherches du centre", c.hud, courts, Callable(), func(out): _camp_libre(c, out))
	c.commandes.choisir([c.gens.gens[0]])
	c.hud.ordres.lettrer()
	for k in 3:
		await tailles("cité : bâtir, page %d" % (k + 1), c.hud, courts, Callable(), func(out): _camp_libre(c, out))
		c.hud.ordres.cases[-1].action.call()
	for e in ["3A4", "3B1", "3B2", "3B3", "3D3"]:
		c.village._apprendre(e)
	for type in ["marche", "civique"]:
		var b := {}
		for k in 400:
			var q: Vector2 = c.village.caler(c.monde.site + Vector2.from_angle(k * 0.7) * (14.0 + k * 0.2))
			if c.village.refus(type, q) == "":
				c.gens.stock = {"nourriture": 900, "bois": 900, "pierre": 900, "or": 900, "poterie": 0, "tissu": 0, "bien": 0, "livre": 0, "charbon": 0}
				b = c.village.fonder(type, q)
				c.village.routes.desservir(b)
				c.village.batir(b, 1, 9999.0)
				break
		c.commandes.choisir([])
		c.commandes.objet = {"genre": "batiment", "n": b.get("n", -1)}
		for k in 2 if type == "marche" else 1:
			await tailles("cité : %s, page %d" % [type, k + 1], c.hud, courts, Callable(), func(out): _camp_libre(c, out))
			c.hud.ordres.cases[-1].action.call()
	c.commandes.objet = {}
	c.hud.ouvrir_arbre()
	await tailles("cité : arbre des trois âges", c.hud.arbre, courts)
	c.hud.arbre.fermer()
	c.queue_free()


## Les zones de l'Âge III : l'outil, les fiches, les pouvoirs, la Gestion.
func _zones() -> void:
	var c = await _ouvrir_camp()
	var courts := [ECRANS[0], ECRANS[1], ECRANS[3], ECRANS[5], ECRANS[6]]
	var libre := func(out): _camp_libre(c, out)
	c._fx.reduce = true
	for k in 2:
		c.village._passer()
		while c.passage == null:
			await process_frame
		while c.passage != null:
			await process_frame
		c.hud.nouvel_age.fermer()
	var v = c.village
	var z = v.zones
	var s: Vector2 = c.monde.site
	c.combat.dans = 1e9
	for e in ["3A2", "3A4"]:
		v._apprendre(e)
	c.commandes.choisir([])
	c.commandes.zoner()
	await tailles("zones : l'outil", c.hud, courts, Callable(), libre)
	c.commandes.pose = ""
	z.ouvertes = {"agricole": true, "residentielle": true}
	c.gens.stock = {"nourriture": 900, "bois": 90000, "pierre": 90000, "or": 900, "poterie": 0, "tissu": 0, "bien": 0, "livre": 0, "charbon": 0}
	for k in 16:   # une rue où il y a de la place
		var u := Vector2.from_angle(TAU * k / 16.0)
		v.routes.poser(v.routes.trace(s + Vector2(0, 12), s + u * 14.0))
		v.routes.poser(v.routes.trace(s + u * 14.0, s + u * 90.0))
		z.tracer("agricole", s + u * 55.0 - Vector2.ONE * 40.0, s + u * 55.0 + Vector2.ONE * 40.0)
		if z.libres("agricole").size() > 3:
			break
	c.gens.stock = {"nourriture": 900, "bois": 900, "pierre": 900, "or": 900, "poterie": 0, "tissu": 0, "bien": 0, "livre": 0, "charbon": 0}
	var p = c.gens.gens[0]
	z._pousser("agricole")
	z.installer([p], "agricole", s)
	for k in 600:
		if p.habitant > 0:
			break
		c.avancer(0.5)
	check("zones : quelqu'un s'est installé", p.habitant > 0)
	var chez: Dictionary = z.maison(p)
	chez.nourri = 0.2   # sa fiche la plus longue
	chez.membres = 5.0
	for o in [["un habitant", {"genre": "habitant", "n": p.n}], ["sa ferme", {"genre": "batiment", "n": chez.n}], ["son champ", {"genre": "batiment", "n": chez.champ}],
			["la zone", {"genre": "zone", "n": 0, "type": "agricole", "pos": chez.pos}]]:
		c.commandes.objet = o[1]
		await tailles("zones : " + o[0], c.hud, courts, Callable(), libre)
	c.commandes.objet = {}
	var ge = c.gestion
	ge.ouvrir("zones")
	await tailles("zones, gestion : la ligne Zones", ge._hote, courts)
	ge.fermer()
	c.hud.aide.ouvrir()
	await tailles("zones : l'aide", c.hud.aide, courts)
	c.hud.aide.fermer()
	c.queue_free()


func _gestion_camp() -> void:
	var c = await _ouvrir_camp()
	var ge = c.gestion
	var e := [ECRANS[0], ECRANS[1], ECRANS[5], ECRANS[6]]
	ge.ouvrir()
	for k in ge.PlanCamp.CALQUES.keys().filter(func(x): return x != "zones") + ["evolutions", "passage"]:   # les zones : _zones
		ge.choisir(k)
		await tailles("camp, gestion : " + k, ge._hote, e)
	ge.choisir("bois")
	ge.voir_quartier(ge.plan.quartier_en(c.monde.site))
	await tailles("camp, gestion : un lieu", ge._hote, e)
	ge.voir_objet(0)
	await tailles("camp, gestion : un bâtiment", ge._hote, e)
	ge.fermer()
	c.queue_free()


func _gestion() -> void:
	var g = await _ouvrir_ville()
	var ge = g._gestion
	ge.open()
	for i in ge.TABS.size():
		ge._set_tab(i)
		await tailles("gestion : " + ge.TABS[i], ge._root, [ECRANS[0], ECRANS[1], ECRANS[5]])
	var c = ge.carte
	for k in ["moral", "crime", "priorites", "argent", "opinion"]:
		c.choisir(k)
		await tailles("gestion : " + k, ge._root, [ECRANS[0], ECRANS[1], ECRANS[5]])
	c.choisir("eau")
	c.voir_quartier(int(c._pires().l[0].k) if c._pires().has("l") else 0)
	await tailles("gestion : un quartier", ge._root, [ECRANS[0], ECRANS[1], ECRANS[5]])
	c.voir_objet(g._bld.keys().filter(func(id): return int(g._bld[id].kind) == 1)[0])
	await tailles("gestion : un bâtiment", ge._root, [ECRANS[0], ECRANS[1], ECRANS[5]])
	c.choisir("moral")
	for f in [["bloc", "moral"], ["fait", "chomage"], ["pb", "emploi"], ["regler", ""], ["cherche", ""]]:
		c.ouvrir(f[0], f[1])
		await tailles("gestion : fenêtre %s %s" % f, ge._root, [ECRANS[0], ECRANS[1], ECRANS[5]])
	ge.close()
	c.epingles = ["moral", "caisse", "budget"]
	await tailles("gestion : blocs épinglés", ge.epingles, ECRANS, Callable(), func(out):
		for b in ge.epingles._col.get_children():
			if b.is_visible_in_tree():
				for autre in [g._budget_button, g._cadran._coins[1][0]]:
					if b.get_global_rect().grow(-1.0).intersects(autre.get_global_rect()):
						out.append("« %s » recouvre %s" % [b.id, autre]))


## Le bas de ce panneau (ou de chacun de ses boutons, pour les options d'un outil) est au-dessus
## du bord de la planète.
func _hors_planete(g, p: Control) -> bool:
	var c: Vector2 = g._cadran.centre()
	for x: Control in (p.get_children() if p in g._sub_rows.values() else [p]):
		var r := x.get_global_rect()
		var pres := Vector2(clampf(c.x, r.position.x, r.end.x), r.end.y)
		if pres.distance_to(c) < g._cadran.R * g._cadran.e:
			return false
	return true


func _sans_croisement(nom: String, a: Control, b: Control) -> void:
	var r := a.get_global_rect().grow(-1.0)
	check(nom + " ne se recouvrent pas", not r.intersects(b.get_global_rect()), "%s %s" % [Rect2i(r), Rect2i(b.get_global_rect())])
