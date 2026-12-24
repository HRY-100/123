extends SceneTree
## Âge I : le camp de 8 personnes, dirigées comme dans Age of Empires. Souris et clavier sont de
## vrais événements (Input.parse_input_event) ; les règles se vérifient en faisant passer le temps
## du jeu sans attendre. Écrit dans user://essai_camp.json, jamais dans le camp du joueur.
## godot --headless --path . -s res://outils/tests/test_camp.gd

const Fichier := preload("res://bench/ages/sauvegarde.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Gens := preload("res://bench/ages/gens.gd")
const SCENE := "res://bench/ages/camp.tscn"

var c
var ok := 0
var ko := 0


func _initialize() -> void:
	_tout()


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func images(n := 2) -> void:
	for i in n:
		await process_frame


func ouvrir(demande: Dictionary) -> void:
	Lien.demande = demande
	change_scene_to_file(SCENE)
	await images(3)
	c = current_scene
	while not c._booted:
		await process_frame
	c.pause = true      # le temps n'avance que lorsque l'essai le demande
	root.size = Vector2i(1920, 1080)   # après les réglages d'affichage, qui la changent
	await create_timer(0.8).timeout    # l'écran de chargement s'efface
	await images(3)


# --- Souris et clavier -----------------------------------------------------------------------

func bouton(p: Vector2, b: MouseButton, bas: bool, maj := false, ctrl := false) -> void:
	var e := InputEventMouseButton.new()
	e.position = root.get_final_transform() * p
	e.global_position = e.position
	e.button_index = b
	e.pressed = bas
	e.shift_pressed = maj
	e.ctrl_pressed = ctrl
	Input.parse_input_event(e)


func bouger(p: Vector2, masque := 0) -> void:
	var e := InputEventMouseMotion.new()
	e.position = root.get_final_transform() * p
	e.global_position = e.position
	e.button_mask = masque
	Input.parse_input_event(e)
	await images(2)


func clic(p: Vector2, b := MOUSE_BUTTON_LEFT, maj := false, ctrl := false) -> void:
	await bouger(p)
	bouton(p, b, true, maj, ctrl)
	await process_frame
	bouton(p, b, false, maj, ctrl)
	await images(2)


func rectangle(a: Vector2, b: Vector2, maj := false) -> void:
	await bouger(a)
	bouton(a, MOUSE_BUTTON_LEFT, true, maj)
	for k in 4:
		await bouger(a.lerp(b, (k + 1) / 4.0), MOUSE_BUTTON_MASK_LEFT)
	bouton(b, MOUSE_BUTTON_LEFT, false, maj)
	await images(2)


func touche(k: Key, maj := false, ctrl := false, physique := KEY_NONE) -> void:
	for bas in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = physique if physique != KEY_NONE else k
		e.pressed = bas
		e.shift_pressed = maj
		e.ctrl_pressed = ctrl
		Input.parse_input_event(e)
		await images(2)


## Où cliquer pour toucher ce point du sol, à cette hauteur.
func ecran(p: Vector2, haut := 0.0) -> Vector2:
	return c._cam.unproject_position(Vector3(p.x, c.hauteur(p) + haut, p.y))


func corps(p) -> Vector2:
	return ecran(p.pos, 0.9)


## La vue va là tout de suite.
func voir(p: Vector2, distance := 40.0) -> void:
	c.centrer(p, true)
	c.dist_but = distance
	c.dist = distance
	await images(4)


## Ressource de ce genre la plus proche du camp.
func proche(genre: String, sauf := []) -> Dictionary:
	var mieux := {}
	for g in c.monde.gisements.values():
		if g.genre == genre and not g.n in sauf and (mieux.is_empty() or g.pos.distance_to(c.monde.site) < mieux.pos.distance_to(c.monde.site)):
			mieux = g
	return mieux


## Les bêtes ne passent pas devant ce que l'essai vise.
func eloigner(p: Vector2) -> void:
	for a in c.monde.animaux:
		if a.lieu == 0 and a.pos.distance_to(p) < 22.0:
			a.pos = c.monde.point_libre(p + (a.pos - p).normalized() * 30.0)
			a.foyer = a.pos
			a.but = a.pos
			a.vitesse = 0.0


func noms(l: Array) -> String:
	return " ".join(l.map(func(p): return p.nom))


## Tout le monde devant la tente, mains vides, sans ordre.
func rassembler() -> void:
	for p in c.gens.gens:
		c.gens.arreter([p])
		p.charge = 0
		var a: float = PI * 0.5 + (p.n - 4.5) * 0.42
		p.pos = c.monde.site + Monde.FEU + Vector2(cos(a), sin(a)) * 3.4
	for r in c.gens.stock:
		c.gens.stock[r] = 0
	c.commandes.choix.clear()
	c.commandes.objet = {}


# --- L'essai ---------------------------------------------------------------------------------

func _tout() -> void:
	Fichier.chemin = "user://essai_camp.json"
	Preferences.chemin = "user://essai_camp.cfg"
	await ouvrir({"action": "nouveau", "graine": 4242})
	await _depart()
	await _choisir()
	await _ordonner()
	await _vue()
	await _regles()
	await _interface()
	await _sauver()
	await _accueil()
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _depart() -> void:
	var g: Array = c.gens.gens
	check("8 personnes : 4 hommes, 4 femmes", g.size() == 8 and g.filter(func(p): return p.femme).size() == 4)
	check("rien en réserve, personne au travail", c.gens.stock.values().all(func(n): return n == 0) and c.gens.sans_ouvrage().size() == 8)
	check("ni route, ni quartier, ni bâtiment", Array(c._road).max() == 0 and Array(c._zone).max() == 0 and Array(c._lot).max() == -1)
	var z: int = c.monde.zone(g[0].pos)
	for e in [["arbre", 45.0], ["baies", 30.0], ["pierre", 40.0], ["poisson", 90.0]]:
		var r := proche(e[0])
		var d: float = r.pos.distance_to(c.monde.site) if not r.is_empty() else INF
		check("%s à moins de %d m, et l'on peut y aller" % [e[0], int(e[1])], d < e[1] and c.monde.place(r, g[0].pos, [], z) != Vector2.INF, "%.0f m" % d)
	var cerf := INF
	for a in c.monde.animaux:
		cerf = minf(cerf, a.pos.distance_to(c.monde.site))
	check("un troupeau à moins de 70 m", cerf < 70.0, "%.0f m" % cerf)


func _choisir() -> void:
	var g: Array = c.gens.gens
	var cmd = c.commandes
	await voir(c.monde.site + Monde.FEU, 34.0)
	await clic(corps(g[2]))
	check("clic gauche : une personne", cmd.choix == [g[2]], noms(cmd.choix))
	await create_timer(0.4).timeout
	await clic(corps(g[4]), MOUSE_BUTTON_LEFT, true)
	check("Maj + clic : elle s'ajoute", cmd.choix == [g[2], g[4]], noms(cmd.choix))
	await create_timer(0.4).timeout
	await clic(corps(g[2]), MOUSE_BUTTON_LEFT, true)
	check("Maj + clic encore : elle se retire", cmd.choix == [g[4]], noms(cmd.choix))
	var r := Rect2(corps(g[0]), Vector2.ZERO)
	for p in g:
		r = r.expand(corps(p))
	r = r.grow(40.0)
	await rectangle(r.position, r.end)
	check("rectangle : les 8", cmd.choix.size() == 8, noms(cmd.choix))
	await rectangle(corps(g[3]) + Vector2(18, 45), corps(g[3]) - Vector2(18, 45))
	check("rectangle tiré vers le haut : une seule", cmd.choix == [g[3]], noms(cmd.choix))
	await clic(ecran(c.monde.site + Vector2(18, 14)))
	check("clic sur le sol : plus personne", cmd.choix.is_empty())
	await create_timer(0.4).timeout
	await clic(corps(g[1]))
	await clic(corps(g[1]))
	check("double-clic : toutes celles de l'image", cmd.choix.size() == 8, noms(cmd.choix))
	await touche(KEY_ESCAPE)
	check("Échap : plus personne, sans ouvrir le menu", cmd.choix.is_empty() and not c.hud.fenetre_ouverte())
	await clic(corps(g[5]), MOUSE_BUTTON_LEFT, false, true)
	check("Ctrl + clic : toutes celles de l'image", cmd.choix.size() == 8)
	# Groupes : la touche 1 du clavier français donne « & ».
	cmd.choisir([g[0], g[1], g[2]])
	await touche(KEY_AMPERSAND, false, true, KEY_1)
	cmd.choisir([g[5], g[6]])
	await touche(233 as Key, false, true, KEY_2)
	await touche(KEY_AMPERSAND, false, false, KEY_1)
	check("groupe 1 rappelé, clavier français", cmd.choix == [g[0], g[1], g[2]], noms(cmd.choix))
	await touche(KEY_2, true, false, KEY_2)
	check("Maj + 2 : le groupe s'ajoute", cmd.choix.size() == 5, noms(cmd.choix))
	await voir(c.monde.site + Vector2(120, 120))
	await touche(KEY_AMPERSAND, false, false, KEY_1)
	await touche(KEY_AMPERSAND, false, false, KEY_1)
	check("1 deux fois : la vue va au groupe", c.vise_but.distance_to(g[1].pos) < 6.0, str(c.vise_but))
	cmd.choix.clear()
	await touche(KEY_COLON, false, false, KEY_PERIOD)
	var a = cmd.choix[0] if cmd.choix.size() == 1 else null
	await touche(KEY_COLON, false, false, KEY_PERIOD)
	check("sans ouvrage : une, puis la suivante", a != null and cmd.choix.size() == 1 and cmd.choix[0] != a)
	await touche(KEY_COLON, true, false, KEY_PERIOD)
	check("Maj : tous les sans ouvrage", cmd.choix.size() == 8)
	await touche(KEY_H)
	check("H : la grande tente est choisie et vue", cmd.objet.get("genre") == "tente" and cmd.choix.is_empty() and c.vise_but.distance_to(c.monde.site) < 1.0)


func _ordonner() -> void:
	var g: Array = c.gens.gens
	var cmd = c.commandes
	rassembler()
	# Aller, en groupe.
	await voir(c.monde.site + Vector2(6, 14), 44.0)
	cmd.choisir(g.slice(0, 5))
	var but: Vector2 = c.monde.site + Vector2(11, 17)
	await clic(ecran(but), MOUSE_BUTTON_RIGHT)
	check("clic droit : les 5 partent, temps arrêté ou non", g.slice(0, 5).all(func(p): return p.etat == "marche") and g[5].etat == "repos")
	c.avancer(12.0)
	var arrives: Array = g.slice(0, 5)
	var ecart := INF
	for i in 5:
		for j in range(i + 1, 5):
			ecart = minf(ecart, arrives[i].pos.distance_to(arrives[j].pos))
	check("ils arrivent autour du point, chacun à sa place", arrives.all(func(p): return p.etat == "repos" and p.pos.distance_to(but) < 4.0) and ecart > 1.0, "écart %.1f m" % ecart)
	# Récolter au clic droit : arbre, buisson, pierre.
	for e in [["arbre", "Couper du bois", 5.0], ["baies", "Cueillir des baies", 0.8], ["pierre", "Ramasser de la pierre", 0.7]]:
		var r := proche(e[0])
		eloigner(r.pos)
		await voir(r.pos, 34.0)
		cmd.choisir([g[5]])
		await bouger(ecran(r.pos, e[2]))
		check("la souris sur %s dit « %s »" % [e[0], e[1]], cmd.intention() == e[1] and c.hud._indice.visible and c.hud._indice_texte.text == e[1], cmd.intention())
		await clic(ecran(r.pos, e[2]), MOUSE_BUTTON_RIGHT)
		check("clic droit sur %s : il y va" % e[0], g[5].genre() == e[0], "%s %s" % [g[5].etat, g[5].genre()])
	var p = g[5]
	while p.charge < 4 and p.etat != "repos":
		c.avancer(0.5)
	check("il ramasse", p.etat in ["travail", "retour"] and p.charge > 0, "%s %d" % [p.etat, p.charge])
	await touche(KEY_X)
	check("X : il s'arrête et garde ce qu'il porte", p.etat == "repos" and p.charge > 0)
	var porte: int = p.charge
	await touche(KEY_R)
	c.avancer(25.0)
	check("R : il rapporte à la tente", c.gens.stock[Monde.RES_PIERRE] == porte and p.charge == 0, str(c.gens.stock))
	# Ordres à la suite.
	rassembler()
	await voir(c.monde.site + Vector2(4, 14), 44.0)
	cmd.choisir([g[0]])
	var a: Vector2 = c.monde.site + Vector2(-6, 17)
	var b: Vector2 = c.monde.site + Vector2(14, 13)
	await clic(ecran(a), MOUSE_BUTTON_RIGHT)
	await clic(ecran(b), MOUSE_BUTTON_RIGHT, true)
	var passe := INF
	for k in 200:
		c.avancer(0.1)
		passe = minf(passe, g[0].pos.distance_to(a))
	check("Maj + clic droit : d'abord là, ensuite ici", passe < 1.5 and g[0].pos.distance_to(b) < 1.5, "%.1f m, %.1f m" % [passe, g[0].pos.distance_to(b)])
	# Cerf et poisson.
	var bete: Dictionary = c.monde.animaux[0]
	await voir(bete.pos, 34.0)
	cmd.choisir([g[0], g[1]])
	await clic(ecran(bete.pos, 0.8), MOUSE_BUTTON_RIGHT)
	check("clic droit sur un cerf : ils chassent", g[0].etat == "chasse" and g[1].etat == "chasse")
	var poisson := proche("poisson")
	await voir(poisson.pos, 34.0)
	cmd.choisir([g[2]])
	await clic(ecran(poisson.pos, c.WATER_Y - c.hauteur(poisson.pos)), MOUSE_BUTTON_RIGHT)
	check("clic droit sur les poissons : il va pêcher", g[2].genre() == "poisson", g[2].genre())
	for k in 24:
		c.avancer(5.0)
	check("chasse et pêche remplissent la nourriture", c.gens.stock[Monde.RES_NOURRITURE] >= 30, str(c.gens.stock))
	# Petite carte : clic gauche pour voir, clic droit pour envoyer.
	rassembler()
	cmd.choisir([g[3]])
	var m: Control = c.hud._carte
	var q: Vector2 = c.monde.site + Vector2(0, 40)
	await clic(m.get_global_transform() * c.hud._vers_carte(q))
	check("clic sur la petite carte : la vue y va, le choix reste", c.vise_but.distance_to(q) < 8.0 and cmd.choix == [g[3]], str(c.vise_but - q))
	await clic(m.get_global_transform() * c.hud._vers_carte(q), MOUSE_BUTTON_RIGHT)
	check("clic droit sur la petite carte : elle y va", g[3].etat == "marche" and g[3].ordre.pos.distance_to(q) < 8.0)


func _vue() -> void:
	await voir(c.monde.site, 44.0)
	bouton(Vector2(960, 540), MOUSE_BUTTON_WHEEL_UP, true)
	await images(2)
	check("molette : la vue s'approche", c.dist_but < 44.0)
	await images(60)
	var ici: Vector2 = c.monde.site + Vector2(10, 8)
	var e0 := ecran(ici)
	await bouger(e0)
	for k in 4:
		bouton(e0, MOUSE_BUTTON_WHEEL_DOWN, true)
	await images(120)
	check("le point sous la souris reste sous la souris", ecran(ici).distance_to(e0) < 6.0, "%.0f px" % ecran(ici).distance_to(e0))
	var v: Vector2 = c.vise_but
	for bas in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = KEY_W    # touche Z du clavier français
		e.keycode = KEY_Z
		e.pressed = bas
		Input.parse_input_event(e)
		await images(12)
	check("Z : la vue monte", c.vise_but.y < v.y - 0.5, "%.1f" % (c.vise_but.y - v.y))
	c.pause = false
	await touche(KEY_P)
	check("P : le temps s'arrête", c.pause)
	await touche(KEY_F2)
	check("F2 : vitesse ×2, le temps repart", c.vitesse == 2.0 and not c.pause)
	c.regler_vitesse(1.0)
	c.pause = true
	await touche(KEY_F10)
	check("F10 : le menu, et le temps s'arrête", c.hud.pause.visible and c.arrete())
	await touche(KEY_ESCAPE)
	await images(40)
	check("Échap ferme le menu", not c.hud.fenetre_ouverte())


func _regles() -> void:
	var g: Array = c.gens.gens
	# 20 par minute et par personne quand la ressource est à 30 m (règle de l'arbre des âges).
	rassembler()
	var loin := {}
	for r in c.monde.gisements.values():
		if r.genre == "arbre" and (loin.is_empty() or absf(r.pos.distance_to(c.monde.site) - 33.0) < absf(loin.pos.distance_to(c.monde.site) - 33.0)):
			loin = r
	c.gens.recolter([g[0]], loin)
	c.avancer(300.0)
	var n: float = c.gens.stock[Monde.RES_BOIS] / 5.0
	check("environ 20 de bois par minute et par personne", n >= 16.0 and n <= 24.0, "%.1f à %.0f m" % [n, loin.pos.distance_to(c.monde.site)])
	# L'arbre s'épuise, on passe au voisin.
	rassembler()
	var arbre := proche("arbre")
	arbre.reste = 25
	c.gens.recolter(g.slice(0, 4), arbre)
	c.avancer(120.0)
	check("arbre épuisé : il disparaît, les 4 continuent plus loin", not c.monde.gisements.has(arbre.n) and g.slice(0, 4).all(func(p): return p.genre() == "arbre" and p.etat != "repos"))
	var places := []
	for p in g.slice(0, 4):
		if p.place != Vector2.INF:
			places.append(p.place)
	var serre := INF
	for i in places.size():
		for j in range(i + 1, places.size()):
			serre = minf(serre, places[i].distance_to(places[j]))
	check("deux personnes ne prennent pas la même place", serre > 0.5, "%.1f m" % serre)
	# Du buisson à la tente, le feu est sur le chemin.
	rassembler()
	c.gens.recolter(g.slice(0, 5), proche("baies"))
	var feu := INF
	for k in 600:
		c.avancer(0.1)
		for p in g:
			feu = minf(feu, p.pos.distance_to(c.monde.site + Monde.FEU))
	check("personne ne marche dans le feu", feu > 1.2 and c.gens.stock[Monde.RES_NOURRITURE] >= 100, "%.1f m, %s" % [feu, c.gens.stock])
	# Changer de ressource.
	rassembler()
	g[0].charge = 6
	g[0].porte = "arbre"
	c.gens.recolter([g[0]], proche("pierre"))
	while g[0].etat != "travail":
		c.avancer(0.1)
	check("passer du bois à la pierre fait perdre le bois porté", g[0].porte == "pierre" and g[0].charge <= 1, "%s %d" % [g[0].porte, g[0].charge])
	g[1].charge = 6
	g[1].porte = "viande"
	c.gens.recolter([g[1]], proche("baies"))
	while g[1].etat != "travail":
		c.avancer(0.1)
	check("passer de la viande aux baies garde la nourriture", g[1].charge >= 6, str(g[1].charge))
	# Obstacles : personne ne traverse l'eau, la tente ni les pierres.
	rassembler()
	var rive := Vector2.INF
	for k in 72:
		for d in [120.0, 160.0, 200.0]:
			var q: Vector2 = c.monde.site + Vector2.from_angle(k * TAU / 72.0) * d
			if rive == Vector2.INF and absf(q.x) < 370.0 and absf(q.y) < 370.0 and c.monde.libre(c.monde.maille(q)) and c.monde.zone(q) != c.monde.zone(g[0].pos):
				rive = q
	var mouille := 0
	var dedans := 0
	c.gens.aller(g, c.monde.site + Vector2(0, -26))   # derrière la tente
	for k in 250:
		c.avancer(0.1)
		for p in g:
			mouille += int(c.hauteur(p.pos) < c.WATER_Y + 0.1)
			dedans += int(p.pos.distance_to(c.monde.site + Monde.TENTE) < 3.6)
	check("ils contournent la tente", dedans == 0 and g.all(func(p): return p.pos.y < c.monde.site.y - 18.0), str(dedans))
	if rive != Vector2.INF:
		c.gens.aller(g, rive)
		for k in 900:
			c.avancer(0.1)
			for p in g:
				mouille += int(c.hauteur(p.pos) < c.WATER_Y + 0.1)
		check("autre rive : ils s'arrêtent au bord, sans marcher dans l'eau", mouille == 0 and g.all(func(p): return p.etat == "repos"), str(mouille))
	# Chasse : le troupeau fuit, la bête abattue nourrit.
	rassembler()
	var bete: Dictionary = {}
	for a in c.monde.animaux:
		if not a.mort and (bete.is_empty() or a.pos.distance_to(c.monde.site) < bete.pos.distance_to(c.monde.site)):
			bete = a
	c.gens.chasser(g.slice(0, 3), bete)
	var t := 0.0
	while not bete.mort and t < 150.0:
		c.avancer(0.5)
		t += 0.5
	check("3 chasseurs abattent un cerf", bete.mort, "%.0f s" % t)
	c.avancer(5.0)
	check("puis ils prennent la viande", g.slice(0, 3).all(func(p): return p.genre() == "viande"))


func _interface() -> void:
	var h = c.hud
	rassembler()
	c.gens.stock[Monde.RES_BOIS] = 120
	c.commandes.choisir(c.gens.gens)
	await create_timer(0.3).timeout
	check("les compteurs suivent", h._nombres[Monde.RES_BOIS].text == "120" and h._oisifs.get_meta("pastille").text == "8" and h._population.text == "8 / 8", h._nombres[Monde.RES_BOIS].text)
	for t in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(2340, 1080), Vector2i(1024, 768)]:
		root.size = t
		await images(6)
		var vue: Rect2 = Rect2(Vector2.ZERO, h.size)
		var l: Array = h.get_children().filter(func(x): return x is PanelContainer and x.visible and x != h._message and x != h._indice)
		var dehors: Array = l.filter(func(x): return not vue.encloses(x.get_global_rect()))
		var sur := []
		for i in l.size():
			for j in range(i + 1, l.size()):
				if l[i].get_global_rect().intersects(l[j].get_global_rect()):
					sur.append([l[i].get_global_rect(), l[j].get_global_rect()])
		check("%d × %d : rien ne sort, rien ne se couvre" % [t.x, t.y], dehors.is_empty() and sur.is_empty(), "%s %s" % [dehors.size(), sur])
	root.size = Vector2i(1920, 1080)
	await images(6)
	# Une personne parmi les choisies : clic sur son portrait.
	var b: Button = h._contenu.get_child(0).get_child(2)
	await clic(b.get_global_rect().get_center())
	check("clic sur un portrait : elle seule", c.commandes.choix == [c.gens.gens[2]], noms(c.commandes.choix))
	check("un clic sur un panneau ne touche pas au sol", c.gens.gens[2].etat == "repos")


func _sauver() -> void:
	var g: Array = c.gens.gens
	rassembler()
	c.gens.recolter(g.slice(0, 3), proche("arbre"))
	c.gens.recolter(g.slice(3, 5), proche("baies"))
	c.gens.aller([g[5]], c.monde.site + Vector2(10, 12))
	c.gens.aller([g[5]], c.monde.site + Vector2(-10, 12), true)
	c.commandes.choisir([g[0], g[1]])
	c.commandes._groupe(4, true, false)
	c.avancer(37.0)
	var avant: Dictionary = c.etat()
	var restes := {}
	for r in c.monde.gisements.values():
		restes[r.genre] = restes.get(r.genre, 0) + r.reste
	check("le camp s'enregistre", c.enregistrer() and not Fichier.lire().is_empty())
	await ouvrir({"action": "reprendre"})
	g = c.gens.gens
	var memes := g.size() == 8
	for k in g.size():
		var e: Dictionary = avant.gens[k]
		memes = memes and g[k].nom == e.nom and g[k].charge == e.charge and g[k].pos.distance_to(Vector2(e.pos[0], e.pos[1])) < 0.1
	check("repris : mêmes personnes, mêmes charges, mêmes endroits", memes)
	var restes2 := {}
	for r in c.monde.gisements.values():
		restes2[r.genre] = restes2.get(r.genre, 0) + r.reste
	check("mêmes ressources, au nombre près", restes == restes2 and c.gens.stock == avant.stock, "%s %s / %s %s" % [restes, avant.stock, restes2, c.gens.stock])
	check("chacun reprend son ordre", g[0].genre() == "arbre" and g[3].genre() == "baies" and c.commandes.groupes.get(4, []) == [g[0], g[1]])
	var s: int = c.gens.stock[Monde.RES_BOIS]
	c.avancer(60.0)
	check("et le travail continue", c.gens.stock[Monde.RES_BOIS] > s, "%d puis %d" % [s, c.gens.stock[Monde.RES_BOIS]])
	c.quitter_vers_accueil()
	await images(3)


func _accueil() -> void:
	var M = load("res://bench/ui/menu_accueil.gd")
	var m = M.new()
	root.add_child(m)
	await images(4)
	m.boutons["Âge I : le camp"].pressed.emit()
	await images(4)
	check("accueil : le camp enregistré est proposé", m.ouverture.visible and m.fenetre_ouverte() and "au jour" in m.ouverture._texte.text, m.ouverture._texte.text)
	m.ouverture.fermer()
	for f in ["{ pas du json", JSON.stringify({"version": 99, "graine": 1})]:
		var w := FileAccess.open(Fichier.chemin, FileAccess.WRITE)
		w.store_string(f)
		w.close()
		check("fichier abîmé ou trop récent : ignoré, une copie est gardée", Fichier.lire().is_empty() and FileAccess.get_file_as_string(Fichier.chemin + ".illisible") == f)
	for f in [Fichier.chemin, Fichier.chemin + ".illisible"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	# Sans camp enregistré, le bouton ouvre aussitôt un nouveau camp.
	m.boutons["Âge I : le camp"].pressed.emit()
	var debut := Time.get_ticks_msec()
	while Time.get_ticks_msec() - debut < 40000 and not (current_scene and current_scene.scene_file_path == SCENE and current_scene._booted):
		await process_frame
	c = current_scene
	var parti: bool = c != null and c.scene_file_path == SCENE
	check("accueil : sans camp enregistré, il s'ouvre aussitôt", parti and c.gens.gens.size() == 8 and c.jour() == 1)
	if parti:
		c._parti = true   # ne pas enregistrer en sortant
