extends SceneTree
## Étape 4 de 10_PLANETE_ZOOM_CONTINU.md : fonder une ville CITÉ sur un carré de la planète.
##
## Choix d'un carré constructible ; demande passée au jeu comme depuis la planète ; nouvelle
## partie de type « Planète » à la taille demandée ; terrain identique, case par case, à celui
## que donne le générateur de la planète ; parts d'eau et de relief proches du résumé montré
## au joueur ; première route ; sauvegarde, autre partie, rechargement (même terrain, même
## adresse) ; adresse fausse dans une sauvegarde → plaine ; même carré → même graine.
##     godot --headless --path . -s res://outils/tests/test_fonder.gd

const Gen := preload("res://bench/planete/planete_gen.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const TAILLE := 128
const SLOT := 5

var ok := 0
var ko := 0
var g
var t := 0.0
var lance := false
var gen
var carre := Vector3i(-1, -1, -1)
var resume := {}
# Suivi image par image : écrans de chargement apparus, images où le menu d'accueil se voit.
var ecrans := 0
var menus := 0
var _opaque := false


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"   # pas les villes du joueur
	gen = Gen.new(4242, 6)
	# Premier carré bien constructible le long d'un parallèle (recherche déterministe).
	for k in 400:
		var d := Vector3(cos(k * 0.37), 0.25 + 0.3 * sin(k * 0.11), sin(k * 0.37)).normalized()
		var c: Vector3i = gen.carre_de(d)
		var r: Dictionary = gen.resume_carre(c.x, c.y, c.z)
		if r.terre > 55.0 and r.eau > 3.0:   # un peu d'eau : le test vérifie aussi l'eau
			carre = c
			resume = r
			break
	if carre.x < 0:
		for k in 400:
			var d := Vector3(cos(k * 0.37), 0.25 + 0.3 * sin(k * 0.11), sin(k * 0.37)).normalized()
			var c: Vector3i = gen.carre_de(d)
			var r: Dictionary = gen.resume_carre(c.x, c.y, c.z)
			if r.terre > 55.0:
				carre = c
				resume = r
				break
	check("carré constructible trouvé", carre.x >= 0, "%s %s" % [carre, resume])
	Lien.demande = {"endroit": true, "graine": 4242, "niveau": 6, "face": carre.x, "x": carre.y, "y": carre.z, "taille": TAILLE, "nom": "Test planète"}
	g = (load("res://bench/game_scene.tscn") as PackedScene).instantiate()
	root.add_child(g)
	current_scene = g


func _suivre() -> void:
	var j = current_scene
	if j == null or j.name != "GameScene" or j._loading == null:
		return
	var a: float = j._loading._root.modulate.a if j._loading._root.visible else 0.0
	if a > 0.99 and not _opaque:
		ecrans += 1
	_opaque = a > 0.99
	if j._ui and j._ui._menu and j._ui._menu.visible and a < 0.99:
		menus += 1


## Ouvre le jeu avec une demande « entrer » pour ce carré ; attend la ville ou le menu.
func _entrer(c: Vector3i) -> void:
	Lien.demande = {"action": "entrer", "graine": 4242, "niveau": 6, "face": c.x, "x": c.y, "y": c.z}
	ecrans = 0
	menus = 0
	_opaque = false
	change_scene_to_file("res://bench/game_scene.tscn")
	await frames(3)
	while current_scene == null or not current_scene._booted or current_scene._loading._active:
		await process_frame
	await frames(5)
	g = current_scene


func _process(dt: float) -> bool:
	t += dt
	_suivre()
	if not lance and g._booted and g.N == TAILLE and g._map_type == g.MAP_PLANETE and g._road.count(0) < g._road.size() and not g._loading._root.visible:
		lance = true
		_suite()
	if t > 600.0:
		print("TEST délai dépassé")
		quit(1)
	return false


func _suite() -> void:
	await frames(10)
	check("demande lue puis vidée", Lien.demande.is_empty())
	check("un seul chargement, sans passer par le menu", ecrans == 1 and menus == 0, "%d chargement(s), %d image(s) de menu" % [ecrans, menus])
	check("partie de type Planète, taille %d" % TAILLE, g._map_type == g.MAP_PLANETE and g.N == TAILLE)
	# Genre vide et système = la planète elle-même : valeurs par défaut (système planétaire).
	check("adresse du carré notée", g._planete == {"graine": 4242, "niveau": 6, "face": carre.x, "x": carre.y, "y": carre.z,
		"genre": "", "systeme": [4242, 6], "endroit": true}, str(g._planete))
	check("nom de la ville", g._city_name == "Test planète")
	# Terrain case par case contre le générateur (indépendamment du jeu).
	var base: float = gen.base_carre(carre.x, carre.y, carre.z)
	var faux := 0
	var nb := [0, 0, 0]
	var mid := TAILLE >> 1
	for z in TAILLE:
		for x in TAILLE:
			var h: float = gen.altitude(gen.dir_case(carre.x, carre.y, carre.z, x, z, TAILLE, true))
			var tc: Array = Gen.type_case(h, base, true)
			var attendu: int = [g.T_LAND, g.T_WATER, g.T_HILL][tc[0]]
			if attendu == g.T_HILL and absi(z - mid) <= 1:
				attendu = g.T_LAND
			if g._terrain[z * TAILLE + x] != attendu:
				faux += 1
			nb[g._terrain[z * TAILLE + x]] += 1
	check("terrain = planète, case par case (%d cases)" % (TAILLE * TAILLE), faux == 0, "%d différences" % faux)
	var n2 := float(TAILLE * TAILLE)
	var eau: float = nb[g.T_WATER] / n2 * 100.0
	var rel: float = nb[g.T_HILL] / n2 * 100.0
	check("eau proche du résumé (± 6 points)", absf(eau - resume.eau) < 6.0, "%.1f %% / %.1f %%" % [eau, resume.eau])
	check("relief proche du résumé (± 6 points)", absf(rel - resume.relief) < 6.0, "%.1f %% / %.1f %%" % [rel, resume.relief])
	var route := 0
	for x in TAILLE:
		if g._road[mid * TAILLE + x] != 0:
			route += 1
	check("première route tracée", route > TAILLE / 4, "%d cases" % route)
	# Même carré, même graine de partie.
	var graine1: int = g._map_seed
	check("graine de partie tirée de l'adresse", graine1 == absi(hash([4242, 6, carre.x, carre.y, carre.z])) % 100000)
	# Sauvegarde, autre partie, rechargement.
	var terr: PackedByteArray = g._terrain.duplicate()
	var sv: bool = g._save(SLOT)
	check("sauvegarde écrite", sv)
	var txt: String = FileAccess.get_file_as_string(g._slot_path(SLOT))
	check("adresse dans la sauvegarde", txt.find("\"planete\"") > 0)
	check("résumé de l'emplacement : carte « Planète »", str(g._slot_meta(SLOT).get("map", "")) == "Planète", str(g._slot_meta(SLOT).get("map", "")))
	await g._new_game(0, "Autre", 50000.0, 64)
	await frames(5)
	check("autre partie : plaine 64, adresse effacée", g._map_type == 0 and g.N == 64 and g._planete.is_empty())
	var lo: bool = await g._load(SLOT, true)
	await frames(10)
	check("rechargement", lo and g._map_type == g.MAP_PLANETE and g.N == TAILLE, "map %d N %d" % [g._map_type, g.N])
	check("adresse rechargée", g._planete.get("face", -1) == carre.x and g._planete.get("x", -1) == carre.y and g._planete.get("y", -1) == carre.z)
	check("même terrain après rechargement", g._terrain == terr)
	check("même graine après rechargement", g._map_seed == graine1)
	# Adresses fausses.
	check("adresse incomplète refusée", g._planete_valide({"graine": 1, "niveau": 6, "face": 0}).is_empty())
	check("face hors bornes refusée", g._planete_valide({"graine": 1, "niveau": 6, "face": 7, "x": 0, "y": 0}).is_empty())
	check("x hors bornes refusé", g._planete_valide({"graine": 1, "niveau": 6, "face": 0, "x": 64, "y": 0}).is_empty())
	check("niveau hors bornes refusé", g._planete_valide({"graine": 1, "niveau": 12, "face": 0, "x": 0, "y": 0}).is_empty())
	check("adresse correcte acceptée", not g._planete_valide({"graine": 1, "niveau": 6, "face": 0, "x": 63, "y": 0}).is_empty())
	# Entrer dans la ville fondée : un seul chargement ; ville introuvable : menu, jeu utilisable.
	await _entrer(carre)
	check("entrer : bonne ville, un seul chargement, pas de menu", g._map_type == g.MAP_PLANETE and g._terrain == terr and ecrans == 1 and menus == 0 and g._ui_layer.visible,
		"%d chargement(s), %d image(s) de menu" % [ecrans, menus])
	var vide := Vector3i(-1, 0, 0)
	for k in 64:
		if not FileAccess.file_exists(Registre.chemin_ville(4242, 6, 0, k, 0)):
			vide = Vector3i(0, k, 0)
			break
	await _entrer(vide)
	check("ville introuvable : menu d'accueil, un seul chargement", g._ui._menu.visible and g._map_type != g.MAP_PLANETE and ecrans == 1 and g._road.count(0) < g._road.size(), "%d chargement(s), menu %s, carte %d" % [ecrans, g._ui._menu.visible, g._map_type])
	await g._new_game(0, "Après", 50000.0, 64)
	check("le jeu reste utilisable ensuite", g._city_name == "Après" and g._booted)
	print("TEST FONDER : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
