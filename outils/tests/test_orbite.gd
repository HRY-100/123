extends SceneTree
## Style « Orbite » : chaque action a son propre mouvement, et rien ne reste en travers quand on
## va vite, quand les animations sont réduites ou au clavier.
## godot --headless --path . -s res://outils/tests/test_orbite.gd [-- accueil|ville|vues]
## Doit finir par « TEST orbite : N réussis, 0 échecs ». « vues » (avec un écran) : l'accueil, avec
## les images des fenêtres et du milieu de chaque mouvement dans user://orbite/.

const Accueil := preload("res://bench/accueil/accueil.gd")
const Orbite := preload("res://bench/ui/orbite.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Parties := preload("res://bench/parties.gd")
const DOSSIER := "user://test_orbite_parties/"

var ok := 0
var ko := 0
var t := 0.0
var vues := false
var m


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func _process(dt: float) -> bool:
	t += dt
	if t > 600.0:
		print("TEST délai dépassé")
		quit(1)
	return false


func attendre(s: float) -> void:
	await create_timer(s).timeout


func image(nom: String) -> void:
	if vues:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("user://orbite/%s.jpg" % nom, 0.92)


func touche(code: int) -> void:
	for bas in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = bas
		root.push_input(ev)
	await process_frame


## Fenêtre au repos : rien de masqué, de tourné, de pâle, ni de resté en coulisse.
func _repos(f) -> String:
	if f.has_meta("fantome") or f._centre.material != null or f._centre.has_meta("orbite") or f._centre.get_parent() != f:
		return "masque"
	if not is_equal_approx(f._centre.modulate.a, 1.0) or not is_equal_approx(f.voile.modulate.a, 1.0):
		return "voile"
	for c in [f.cadre, f.tete] + f.corps.get_children() + f.pied.get_children():
		if not is_equal_approx(c.modulate.a, 1.0):
			return "pâle : %s" % c
		if c.offset_transform_enabled and (c.offset_transform_position.length() > 0.5 or absf(c.offset_transform_rotation) > 0.001 or not c.offset_transform_scale.is_equal_approx(Vector2.ONE)):
			return "déplacé : %s" % c
	return ""


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	vues = "vues" in a
	DirAccess.make_dir_recursive_absolute("user://orbite")
	Parties.dossier = DOSSIER
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	Parties._effacer(DOSSIER)
	Preferences.chemin = "user://test_orbite.cfg"
	DirAccess.remove_absolute(Preferences.chemin)
	if a.is_empty() or "ville" in a:
		await _ville()
	if a.is_empty() or "accueil" in a or vues:
		await _accueil()
	DirAccess.make_dir_recursive_absolute(DOSSIER)
	Parties._effacer(DOSSIER)
	DirAccess.remove_absolute(Preferences.chemin)
	print("TEST orbite : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Ville : la pause et les fenêtres suivent les mêmes règles et rendent la main tout de suite.
func _ville() -> void:
	root.size = Vector2i(1600, 900)
	var g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	while not g._booted:
		await process_frame
	var ui = g._ui
	g._fx.reduce = false
	ui._menu.visible = false   # ouvert au démarrage sans partie
	g._set_speed(2.0)
	ui.open_pause()
	await process_frame
	check("pause : ouverture « Lever »", ui._pause.visible and ui._pause_row.material != null)
	await attendre(1.5)
	check("pause : au repos", ui._pause_row.material == null and ui._pause_box.get_children().all(func(c): return is_equal_approx(c.modulate.a, 1.0)))
	ui.open_settings()
	await attendre(1.4)
	ui._settings.fermer()
	check("paramètres fermés : la carte est encore couverte par la pause", not ui._settings.visible and g._pc_modal_open())
	ui.close_pause()
	check("pause fermée : la partie repart tout de suite, l'éclipse se joue à part", not ui._pause.visible and not g._pc_modal_open()
		and ui._pause.has_meta("fantome") and is_equal_approx(g._sim_speed, 2.0), str(g._sim_speed))
	check("éclipse : elle ne prend ni la souris ni le clavier", ui._pause.get_meta("fantome").mouse_behavior_recursive == Control.MOUSE_BEHAVIOR_DISABLED
		and root.gui_get_focus_owner() == null, str(root.gui_get_focus_owner()))
	ui.open_pause()
	check("pause rouverte aussitôt : entière", ui._pause.visible and ui._pause_row.get_parent() == ui._pause and ui._pause_voile.get_parent() == ui._pause)
	await attendre(1.4)
	ui.close_pause()
	await attendre(1.1)
	check("pause : rien ne reste après l'éclipse", not ui._pause.has_meta("fantome") and ui._pause.get_child_count() == 2 and ui._pause_row.material == null)
	g._fx.reduce = true
	ui.open_pause()
	ui.close_pause()
	check("animations réduites : pause fermée d'un coup", not ui._pause.visible and not ui._pause.has_meta("fantome"))
	check("la ville a les couleurs d'Orbite", g.UI_BG == Kit.UI_BG and g._theme.default_font == Kit.police())
	g.queue_free()
	await process_frame
	await process_frame


func _accueil() -> void:
	Accueil.decor_actif = vues
	change_scene_to_file("res://bench/accueil/accueil.tscn")
	while current_scene == null or current_scene.name != "Accueil" or current_scene.menu == null:
		await process_frame
	m = current_scene.menu
	if vues:
		root.mode = Window.MODE_WINDOWED
		await attendre(9.0)
	else:
		root.size = Vector2i(1600, 900)
		await attendre(1.6)
	await _menu()
	await _fenetres()
	await _etapes()
	await _reglages()
	await _boutons()
	await _reduites()
	await _depart()


func _menu() -> void:
	check("polices du thème", Kit.police().base_font != null and Kit.police("titre").base_font != null and Kit.police() != Kit.police("titre"))
	check("menu : le choix est sur le premier bouton utilisable", m._vise == m._premier() and m.vise() == m.boutons.values().find(m._premier()), str(m._vise))
	var bas := 0.0
	var ordre := true
	for i in m.combien():
		var r: Rect2 = m.place(i)
		ordre = ordre and r.position.y >= bas - 0.5
		bas = r.end.y
	check("menu : titre, boutons et ligne du bas, dans l'ordre et à l'écran", ordre and m._devise.position.y + m._devise.size.y <= m.place(0).position.y
		and bas <= m._info.position.y and m._info.position.y + m._info.size.y <= m.size.y, "%.0f / %.0f" % [bas, m._info.position.y])
	await image("01_menu")
	var vus := []
	m.vise_change.connect(func(i): vus.append(i))
	m.boutons["Crédits"].mouse_entered.emit()
	await image("02_menu_choix")
	await attendre(0.9)
	var c: Color = m.boutons["Crédits"].get_theme_color("font_color")
	check("menu : le bouton visé s'éclaire et s'avance, les autres non ; le décor est prévenu", vus == [m.boutons.keys().find("Crédits")] and vus == [4] and m.boutons["Crédits"].offset_transform_position.x > 3.0 and c == Kit.TEXTE
		and m.boutons.values().filter(func(b): return b.offset_transform_position.x > 0.5).size() == 1, str(vus))
	await touche(KEY_UP)
	check("menu au clavier : flèche haut", root.gui_get_focus_owner() == m.boutons["Paramètres"] and m._vise == m.boutons["Paramètres"], str(root.gui_get_focus_owner()))
	await attendre(0.7)
	await image("03_menu_focus")


func _fenetres() -> void:
	for e in [["Paramètres", m.reglages], ["Charger une partie", m.charger], ["Crédits", m.credits]]:
		var b: Button = m.boutons[e[0]]
		var f = e[1]
		b.grab_focus(true)
		m.fx._press(b)
		b.pressed.emit()
		await process_frame
		check("%s : ouverture « Lever », du bouton touché" % e[0], f.visible and f._centre.material != null
			and f._centre.material.get_shader_parameter("inverse") == 0.0 and f._centre.get_node_or_null("Lumiere") != null)
		await attendre(0.33)
		await image("10_lever_%s" % e[1].get_script().resource_path.get_file().get_basename())
		await attendre(1.3)
		var r := _repos(f)
		check("%s : au repos après l'ouverture" % e[0], r == "", r)
		check("%s : le menu n'a plus le clavier" % e[0], not (root.gui_get_focus_owner() in m.boutons.values()), str(root.gui_get_focus_owner()))
		await image("11_%s" % e[1].get_script().resource_path.get_file().get_basename())
		await touche(KEY_ESCAPE)
		var fantome = f.get_meta("fantome") if f.has_meta("fantome") else null
		check("%s : Échap rend la main tout de suite, l'« Éclipse » se joue à part" % e[0], not f.visible and fantome != null
			and f._centre.material.get_shader_parameter("inverse") == 1.0 and not m.fenetre_ouverte())
		check("%s : le bouton du menu reprend le clavier" % e[0], root.gui_get_focus_owner() == b, str(root.gui_get_focus_owner()))
		await attendre(0.3)
		await image("12_eclipse_%s" % e[1].get_script().resource_path.get_file().get_basename())
		await attendre(0.9)
		r = _repos(f)
		check("%s : rien ne reste après la fermeture" % e[0], r == "" and not is_instance_valid(fantome), r)
	# Rouvrir pendant l'éclipse, refermer pendant le lever.
	m.credits.ouvrir()
	m.credits.fermer()
	await attendre(0.2)
	m.credits.ouvrir()
	await attendre(0.1)
	m.credits.fermer()
	m.credits.ouvrir()
	check("ouvrir pendant la fermeture : la fenêtre est là", m.credits.visible and m.credits._centre.get_parent() == m.credits)
	await attendre(1.5)
	check("clics rapides : au repos", _repos(m.credits) == "" and m.credits.visible, _repos(m.credits))
	m.credits.fermer()
	await attendre(1.0)
	m.confirmation.demander("Supprimer la partie ?", "Toutes ses villes seront effacées. Cette action est définitive.", "Supprimer", func(): pass)
	await attendre(1.4)
	check("action grave : lumière rouge, clavier sur « Annuler »", m.confirmation.teinte.r > 0.9 and m.confirmation.teinte.b < 0.5
		and root.gui_get_focus_owner() == m.confirmation._annuler)
	await image("13_confirmation")
	m.confirmation.fermer()
	await attendre(1.0)


func _etapes() -> void:
	var n = m.nouvelle
	m.boutons["Nouvelle partie"].pressed.emit()
	await attendre(1.6)
	await image("20_systeme")
	n.avancer()
	await process_frame
	var ancienne = n._sortante
	check("suivant « Orbite avant » : les deux pages tournent", ancienne != null and n._page.offset_transform_rotation > 0.05, str(n._page.offset_transform_rotation))
	await attendre(0.26)
	check("suivant : l'ancienne page part dans un sens", is_instance_valid(ancienne) and ancienne.offset_transform_rotation < -0.02 and ancienne.offset_transform_scale.x > 1.0)
	await image("21_avant")
	await attendre(1.1)
	check("suivant : au repos", n._sortante == null and _repos(n) == "" and n.etape == 1 and is_equal_approx(n.satellite.modulate.a, 1.0), _repos(n))
	await image("22_difficulte_normale")
	for i in [2, 0]:
		var avant: Color = n.teinte
		n._choix[i].button_pressed = true
		n.choisir_difficulte(i)
		await attendre(0.3)
		check("difficulté %d : le satellite voyage, la lumière glisse" % i, n.satellite.en_route or n.teinte != avant)
		await image("23_satellite_%d" % i)
		await attendre(1.6)
		check("difficulté %d : lumière de la bonne couleur" % i, n.teinte.is_equal_approx(n.Ambiance.ACCENTS[i]), str(n.teinte))
		await image("24_difficulte_%d" % i)
	n.reculer()
	await process_frame
	check("précédent « Orbite arrière » : sens inverse", n._sortante != null and n._page.offset_transform_rotation < -0.05 and n._page.offset_transform_scale.x > 1.1, str(n._page.offset_transform_rotation))
	await attendre(0.22)
	await image("25_arriere")
	# Clics rapides : l'action suivante termine le mouvement en cours.
	for k in 6:
		if k % 2 == 0:
			n.avancer.call() if n.etape == 0 else n.reculer()
		else:
			n.reculer() if n.etape == 1 else n.avancer()
		await process_frame
	await attendre(1.4)
	check("suivant et précédent très vite : une seule page, au repos", n.corps.get_child_count() == 1 and n._coulisse.get_child_count() == 0 and _repos(n) == "", _repos(n))
	if n.etape == 1:
		n.reculer()
		await attendre(1.2)
	n._choix[0].grab_focus()
	await touche(KEY_RIGHT)
	check("au clavier : la flèche choisit la carte suivante", n.systeme == "aleatoire" and n._choix[1].button_pressed, n.systeme)
	await attendre(0.8)
	await image("26_focus_carte")
	await touche(KEY_ENTER)
	check("au clavier : Entrée passe à l'étape suivante", n.etape == 1)
	await attendre(1.2)
	n.fermer()
	await attendre(1.0)


func _reglages() -> void:
	var g = m.reglages
	g.ouvrir()
	g.montrer("Affichage")
	await attendre(1.5)
	g._boutons["Interface"].pressed.emit()
	await process_frame
	var l: Control = g._page.get_child(1)
	check("onglet « Horizon » : plus bas, les lignes montent", l.offset_transform_position.y > 10.0 and l.offset_transform_rotation > 0.0, str(l.offset_transform_position))
	check("onglet : le satellite le suit", g.satellite.en_route and g.satellite.cible == g._boutons["Interface"])
	await attendre(0.12)
	await image("30_horizon")
	g.montrer("Affichage")
	l = g._page.get_child(1)
	check("onglet : plus haut, elles descendent", l.offset_transform_position.y < -10.0 and l.offset_transform_rotation < 0.0, str(l.offset_transform_position))
	await attendre(1.0)
	g.montrer("Interface")
	await attendre(1.0)
	var seg = g._page.get_child(3).get_child(0).get_child(1)
	var a: Rect2 = seg._place()
	seg.boutons[1].button_pressed = true
	seg.boutons[1].pressed.emit()
	await attendre(0.2)
	var b: Rect2 = seg._place()
	check("réglage « Roulis » : le curseur se resserre en route", b.size.x < a.size.x * 0.8 and b.position.x > a.position.x, "%s → %s" % [a, b])
	await image("31_roulis")
	await attendre(0.6)
	check("réglage : arrivé, et enregistré", seg._place().is_equal_approx(seg.boutons[1].get_rect()) and bool(Preferences.lire(Preferences.charger(), "mesures", false)))
	g.fermer()
	await attendre(1.0)


func _boutons() -> void:
	m.credits.ouvrir()
	await attendre(1.4)
	var b: Button = m.credits.pied.get_child(0)
	var e = m.fx.effets(b)
	m.fx._press(b)
	await attendre(0.15)
	check("clic « Onde » : deux cercles et le bouton s'enfonce", e._onde > 0.0 and b.scale.x < 0.999 and e.visible, "%.2f %.3f" % [e._onde, b.scale.x])
	await image("40_onde")
	m.fx._release(b)
	await attendre(1.0)
	check("clic : revenu à sa taille", b.scale.is_equal_approx(Vector2.ONE) and e._onde < 0.0)
	b.grab_focus()
	await attendre(0.1)
	check("focus « Révolution » : anneau visible au clavier", b.has_focus(true) and e._m.get_shader_parameter("anneau") == 1.0)
	await image("41_revolution")
	b.grab_focus(true)
	await process_frame
	await process_frame
	check("focus venu de la souris : pas d'anneau", e._m.get_shader_parameter("anneau") == 0.0)
	b.release_focus()
	await attendre(0.5)
	check("au repos, les effets ne tournent plus", not e.visible and not e.is_processing())
	m.credits.fermer()
	await attendre(1.0)


func _reduites() -> void:
	m.fx.reduce = true
	m.nouvelle.ouvrir()
	await process_frame
	check("animations réduites : pas de cercle", m.nouvelle.visible and m.nouvelle._centre.material == null)
	m.nouvelle.avancer()
	check("animations réduites : l'étape change d'un coup", m.nouvelle.etape == 1 and m.nouvelle._sortante == null and not m.nouvelle._page.offset_transform_enabled)
	m.nouvelle._choix[2].button_pressed = true
	m.nouvelle.choisir_difficulte(2)
	await process_frame
	await process_frame
	check("animations réduites : le satellite ne voyage pas", not m.nouvelle.satellite.en_route and m.nouvelle.teinte.is_equal_approx(m.nouvelle.Ambiance.ACCENTS[2]))
	m.nouvelle.fermer()
	check("animations réduites : fermée d'un coup", not m.nouvelle.visible and not m.nouvelle.has_meta("fantome"))
	m.fx.reduce = false


func _depart() -> void:
	var n = m.nouvelle
	n.ouvrir()
	await attendre(1.2)
	n.avancer()
	await attendre(1.2)
	var lance := [false]
	n.lancee.connect(func(_a, _b, _c): lance[0] = true)
	for c in n.lancee.get_connections():   # sans ouvrir la partie
		if c.callable.get_object() == m:
			n.lancee.disconnect(c.callable)
	n.avancer()
	await attendre(0.25)
	check("lancement « Départ » : la fenêtre s'éloigne", lance[0] and n.cadre.offset_transform_scale.x < 0.99, str(n.cadre.offset_transform_scale))
	await attendre(0.6)
	check("lancement : la fenêtre est fermée et remise en place", not n.visible and n.cadre.offset_transform_scale.is_equal_approx(Vector2.ONE) and is_equal_approx(n.cadre.modulate.a, 1.0))
	var fin := [false]
	m.partir(func(): fin[0] = true; return [{}, "res://bench/accueil/accueil.tscn"])
	await attendre(0.5)
	check("lancement : les étoiles s'étirent", m._noir.material != null and float(m._noir.material.get_shader_parameter("t")) > 0.2)
	await image("50_depart")
	await attendre(1.0)
	check("lancement : puis la partie s'ouvre", fin[0])
