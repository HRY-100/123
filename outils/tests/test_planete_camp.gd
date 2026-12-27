extends SceneTree
## Âge I sur la planète de son choix : « Nouvelle partie » mène au système, on choisit un carré, on y
## installe le camp, on y descend au zoom, il s'enregistre là, on remonte et on y revient.
## godot --headless --path . -s res://outils/tests/test_planete_camp.gd -- parcours|retour|mondes|textes
## MONDES=lune,mars : seulement ceux-là.

const Gen := preload("res://bench/planete/planete_gen.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const Descente := preload("res://bench/planete/descente.gd")
const Planete := preload("res://bench/planete/planete.gd")
const Remontee := preload("res://bench/planete/remontee.gd")
const Parties := preload("res://bench/parties.gd")
const Fichier := preload("res://bench/ages/sauvegarde.gd")
const Preferences := preload("res://bench/ui/preferences.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Monde := preload("res://bench/ages/monde.gd")
const CAMP := "res://bench/ages/camp.tscn"
const Journal := preload("res://outils/tests/test_age4.gd").Journal

var journal := Journal.new()
var ok := 0
var ko := 0
var p                    # la planète
var c                    # le camp
var A := Vector3i(-1, -1, -1)
var ecran_vu := false    # écran de chargement aperçu pendant la descente


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func attendre(f: Callable, images := 9000) -> bool:
	for k in images:
		if f.call():
			return true
		await process_frame
	return false


func passer(n: int) -> void:
	for k in n:
		await process_frame


func _initialize() -> void:
	Parties.dossier = "user://parties_tests/"   # pas les parties du joueur
	Fichier.chemin = "user://essai_planete_camp.json"
	Preferences.chemin = "user://essai_planete_camp.cfg"
	_tout()


## Un parcours bloqué échoue, au lieu d'attendre sans fin : 95 s par partie de l'essai.
func _process(_dt: float) -> bool:
	var parties := maxi(1, OS.get_cmdline_user_args().size()) if not OS.get_cmdline_user_args().is_empty() else 4
	if Time.get_ticks_msec() > 95000 * parties:
		check("dans les temps", false)
		quit(1)
	return false


func _tout() -> void:
	OS.add_logger(journal)
	var args := OS.get_cmdline_user_args()
	var parties := {"textes": _textes, "parcours": _parcours, "retour": _retour, "mondes": _mondes}
	for q in parties:
		if args.is_empty() or q in args:
			await parties[q].call()
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs.slice(0, 3)))
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


## Un carré où il y a de la place, sur le monde que montre la planète.
func _place(gen, terre: float) -> Vector3i:
	for k in 900:
		var q: Vector3i = gen.carre_de(Vector3(cos(k * 0.29), 0.2 + 0.4 * sin(k * 0.13), sin(k * 0.29)).normalized())
		if gen.resume_carre(q.x, q.y, q.z).terre > terre:
			return q
	return Vector3i(-1, -1, -1)


func _mer(gen) -> Vector3i:
	for k in 900:
		var q: Vector3i = gen.carre_de(Vector3(cos(k * 0.31), 0.5 * sin(k * 0.17), sin(k * 0.31)).normalized())
		if gen.resume_carre(q.x, q.y, q.z).eau > 99.0:
			return q
	return Vector3i(-1, -1, -1)


## Ouvre une partie neuve et sa planète, comme le bouton « Commencer ».
func _commencer(systeme: String, difficulte: int, graine: int) -> void:
	var r: Array = Parties.reprise(Parties.creer(systeme, difficulte, graine, true))
	check("la partie s'ouvre sur le système, pas dans une ville", r[1] == "res://bench/planete/planete.tscn", str(r[1]))
	Lien.demande = r[0]
	change_scene_to_file(r[1])
	await attendre(func(): return current_scene != null and current_scene.get("gen") != null and current_scene.get("_b_fonder") != null)
	p = current_scene
	await passer(40)


## Choisit ce carré et s'en approche.
func _aller(q: Vector3i) -> void:
	p.viser(p.gen.centre_carre(q.x, q.y, q.z), 25000.0)
	await attendre(func(): return p._recul < 26000.0, 2000)
	p.choisir(q)
	await passer(5)


## Descend au zoom jusqu'à ce que le camp soit la scène en cours.
func _descendre() -> bool:
	var t := [0]
	var fini := await attendre(func():
		var d = root.get_node_or_null("Descente")
		var j = d.jeu if d and is_instance_valid(d.jeu) else null
		if j and j.get("_loading") and j._loading.get("_root") and j._loading._root.visible:
			ecran_vu = true
		if is_instance_valid(p) and p.is_inside_tree() and p.descente != null and p.descente.etat < Descente.FONDU and Time.get_ticks_msec() / 60 != t[0]:
			t[0] = Time.get_ticks_msec() / 60
			p._zoom(0.85)
		return current_scene != null and current_scene.scene_file_path == CAMP and not current_scene._fond, 20000)
	c = current_scene
	return fini


## « Nouvelle partie » → système solaire → un carré de la Terre → le camp.
func _parcours() -> void:
	await _commencer("solaire", 0, Gen.SOL)
	A = _place(p.gen, 55.0)
	await _aller(A)
	await passer(5)
	check("le bouton installe un camp", p._b_fonder.visible and "camp" in p._b_fonder.text and not p._b_fonder.disabled, p._b_fonder.text)
	check("ni route ni terrassement à payer", not p._b_relier.visible and not p._b_zone.visible and not p._b_planete.visible)
	var mer := _mer(p.gen)
	p.choisir(mer)
	p.fonder()
	check("en pleine mer : refusé, et dit pourquoi", p._b_fonder.disabled and "Pas assez de terrain plat" in p._p_texte.text and p.descente == null, p._p_texte.text.replace("\n", " / "))
	p.choisir(A)
	await passer(2)
	p._p_nom.text = "Clairval"
	p.fonder()
	check("le camp se prépare derrière la planète", await attendre(func(): return p.descente != null and p.descente.jeu != null) and p.descente.jeu.scene_file_path == CAMP)
	check("la planète garde ses couleurs", Kit.age == Kit.AGE_VILLE, str(Kit.age))
	check("prêt sans que rien ne bouge", await attendre(func(): return p.descente.etat == Descente.PRETE))
	check("le texte dit de zoomer", "zoomez" in p._b_renoncer.text and "camp" in p._b_renoncer.text, p._b_renoncer.text)
	check("rien n'est écrit avant l'arrivée", Registre.ville(Registre.lire(p.gen.graine, p.gen.niveau), A.x, A.y, A.z).is_empty())
	check("on arrive dans le camp de l'Âge I", await _descendre())
	check("sans écran de chargement", not ecran_vu)
	if c == null or c.get("gens") == null:
		return
	check("8 personnes, une charrette, pas de tente", c.gens.gens.size() == 8 and not c.village.charrette.is_empty() and c.village.charrette.pleine and not c.village.monte())
	check("une seule tire la charrette", c.gens.gens.filter(func(q): return c.gens.tire(q)).size() == 1)
	check("couleurs de l'Âge I", Kit.age == 1, str(Kit.age))
	check("le nom choisi est gardé", c.nom == "Clairval", c.nom)
	check("facile : des vivres sur la charrette, moins de pillards", c.village.charrette.vivres.get("nourriture", 0) == 100 and c.combat.force < 1.0, str(c.village.charrette.vivres))
	check("enregistré sur la planète dès l'arrivée", FileAccess.file_exists(c.fichier()) and c.fichier().begins_with(Registre.racine), c.fichier())
	var f: Dictionary = Registre.ville(Registre.lire(c._planete.graine, c._planete.niveau), A.x, A.y, A.z)
	check("la planète sait que c'est un camp", bool(f.get("camp", false)) and int(f.get("pop", 0)) == 8 and int(f.get("age", 0)) == 1, str(f))
	check("de quoi vivre autour", _reserves(c), _dire_reserves(c))
	# On bâtit la tente : les vivres sont rangés.
	for k in 400:
		if c.gens.sans_ouvrage().size() == 8:
			break
		c.avancer(0.5)
	var b: Dictionary = c.village.fonder("tente", c.village.caler(c.monde.site))
	check("la grande tente se place sur ce sol", not b.is_empty(), c.village.refus("tente", c.village.caler(c.monde.site)))
	if not b.is_empty():
		c.gens.employer(c.gens.gens, b)
		for k in 800:
			if c.village.monte():
				break
			c.avancer(0.5)
		check("les huit la montent, les vivres y sont rangés", c.village.monte() and c.gens.stock["nourriture"] >= 100 and c.gens.stock["bois"] >= 100, str(c.gens.stock))
	c.enregistrer()
	await _remonter_puis_revenir()


func _remonter_puis_revenir() -> void:
	var avant = c
	var bat: int = c.village.batiments.size()
	c.retour_planete()
	check("Pause → la planète revient", await attendre(func(): return current_scene != null and current_scene.get("gen") != null))
	p = current_scene
	await passer(30)
	check("couleurs de la planète", Kit.age == Kit.AGE_VILLE, str(Kit.age))
	check("le carré montre le camp", p._choix == A and p._b_entrer.visible and "camp" in p._b_entrer.text and "8 personnes" in p._p_texte.text, p._p_texte.text.replace("\n", " / "))
	p.entrer()
	check("on y revient au zoom", await _descendre())
	check("couleurs de l'Âge I au retour aussi", Kit.age == 1, str(Kit.age))
	check("tel qu'on l'a laissé", c.village.batiments.size() == bat and c.gens.gens.size() == 8 and c.nom == "Clairval", "%d bâtiments, même camp en mémoire : %s" % [c.village.batiments.size(), c == avant])
	c.quitter_vers_accueil()
	await attendre(func(): return current_scene != null and current_scene.scene_file_path != CAMP)
	await passer(5)
	check("à l'accueil, « Continuer » nomme le camp", "Clairval, le camp de l'Âge I, jour 1, 8 personnes" in str(Parties.derniere().get("texte", "")), str(Parties.derniere().get("texte", "")))


## « Continuer » : la partie rouvre le camp, sans repasser par la planète ; puis on remonte au zoom.
func _retour() -> void:
	await _commencer("solaire", 2, Gen.SOL)
	A = _place(p.gen, 55.0)
	await _aller(A)
	p._p_nom.text = "Clairval"
	p.fonder()
	await _descendre()
	check("difficile : rien de plus sur la charrette, plus de pillards", c.village.charrette.vivres.is_empty() and c.combat.force > 1.0)
	c.avancer(5.0)
	c.enregistrer()
	var ou: Vector2 = c.village.charrette.pos
	var id := Parties.id_courant()
	Parties.fermer()
	var l: Array = Parties.liste().filter(func(q): return q.id == id)
	check("la partie est dans la liste, avec son camp", l.size() == 1 and l[0].villes.size() == 1 and int(l[0].pop) == 8, str(l.size()))
	Parties.ouvrir(l[0])   # comme menu_accueil.gd
	var r: Array = Parties.reprise(l[0])
	check("« Continuer » rouvre le camp", r[1] == CAMP and r[0].action == "entrer", str(r))
	Lien.demande = r[0]
	change_scene_to_file(r[1])
	await passer(2)
	await attendre(func(): return current_scene != null and current_scene.scene_file_path == CAMP and current_scene._booted and current_scene._loading == null)
	c = current_scene
	check("la charrette n'a pas bougé", c.village.charrette.pos.distance_to(ou) < 0.5 and c.nom == "Clairval" and c.combat.force > 1.0)
	# Remonter à la molette jusqu'à la planète.
	var t := [0]
	var couleurs := {}
	check("en dézoomant, on retrouve la planète", await attendre(func():
		if current_scene == c and Time.get_ticks_msec() / 60 != t[0]:
			t[0] = Time.get_ticks_msec() / 60
			c._zoomer(1.2)
			var d = root.get_node_or_null("Remontee")
			if d and d.etat < Remontee.FONDU:
				couleurs[Kit.age] = true
		return current_scene != null and current_scene != c, 20000))
	p = current_scene
	await passer(20)
	check("pendant ce temps, le camp garde ses couleurs", couleurs.keys() == [1], str(couleurs))
	check("sur le bon carré", p.get("gen") != null and p._choix == A, str(p.get("_choix")))


func _reserves(q) -> bool:
	var n := _compter(q)
	return n.get("arbre", 0) >= 150 and n.get("baies", 0) >= 4 and n.get("pierre", 0) >= 3 and q.monde.animaux.size() >= 4


func _dire_reserves(q) -> String:
	return "%s, %d bêtes" % [_compter(q), q.monde.animaux.size()]


func _compter(q) -> Dictionary:
	var n := {}
	for g in q.monde.gisements.values():
		n[g.genre] = n.get(g.genre, 0) + 1
	return n


## D'autres mondes : le camp y est jouable, avec ou sans eau.
func _mondes() -> void:
	var veut := OS.get_environment("MONDES")
	for m in [["lune", Gen.SOL, 5], ["mars", Gen.SOL, 6], ["ailleurs", 5151, 6]]:
		if veut != "" and not m[0] in veut.split(","):
			continue
		Parties.creer("solaire" if m[1] == Gen.SOL else "aleatoire", 1, m[1], true)
		var sys = p_systeme(m)
		var gen = Gen.new(sys[0], sys[1])
		var q := _place(gen, 40.0)
		check("%s : un carré convient" % m[0], q.x >= 0)
		if q.x < 0:
			continue
		Lien.demande = {"action": "nouveau", "graine": sys[0], "niveau": sys[1], "face": q.x, "x": q.y, "y": q.z, "nom": "Essai", "taille": 64, "genre": gen.genre, "sol": gen.version, "endroit": true, "camp": true}
		change_scene_to_file(CAMP)
		await passer(2)
		await attendre(func(): return current_scene != null and current_scene.scene_file_path == CAMP and current_scene._booted and current_scene._loading == null)
		c = current_scene
		check("%s : 8 personnes, la charrette, de quoi vivre" % m[0], c.gens.gens.size() == 8 and c.village.charrette.pleine and _reserves(c), _dire_reserves(c))
		for k in 400:
			if c.gens.sans_ouvrage().size() == 8:
				break
			c.avancer(0.5)
		check("%s : la grande tente se place" % m[0], c.village.refus("tente", c.village.caler(c.monde.site)) == "", c.village.refus("tente", c.village.caler(c.monde.site)))


func p_systeme(m: Array) -> Array:
	var corps: Array = load("res://bench/planete/systeme_gen.gd").new(m[1]).corps if m[1] == Gen.SOL else []
	for k in corps:
		if m[0] in str(k.nom).to_lower():
			return [int(k.graine), int(k.niveau)]
	return [m[1], m[2]]


## Les mots de la planète et de l'accueil pour une partie qui commence à l'Âge I.
func _textes() -> void:
	var v := {"camp": true, "nom": "Clairval", "age": 1, "jour": 3, "pop": 8}
	check("fiche d'un camp", Parties.dire_camp(v) == "le camp de l'Âge I, jour 3, 8 personnes", Parties.dire_camp(v))
	check("sur la planète : le temps s'y arrête", "arrêté" in Planete.texte_ville(v, 0) and not "habitant" in Planete.texte_ville(v, 0), Planete.texte_ville(v, 0))
	v.merge({"age": 4, "pop": 1}, true)
	check("à l'Âge IV, au singulier", Parties.dire_camp(v) == "la ville de l'Âge IV, jour 3, 1 personne", Parties.dire_camp(v))
	Parties.creer("solaire", 1, Gen.SOL, true)
	check("la marque de la partie est relue", Parties.ouvrir_id(Parties.id_courant()) and Parties.par_les_ages())
	Parties.creer("solaire", 1, Gen.SOL)
	check("une partie de ville ne l'a pas", not Parties.par_les_ages() and Descente.scene({}) == Descente.JEU and Descente.scene({"camp": true}) == Descente.CAMP)
	# La place d'un camp : du plat d'un seul tenant, au milieu du carré.
	var eau := PackedByteArray()
	eau.resize(1024)
	eau.fill(Gen.EAU)
	check("tout en mer : pas de place", Planete.plat_d_un_tenant(eau, 128) == 0)
	var coin := eau.duplicate()
	for y in 6:
		for x in 6:
			coin[y * 32 + x] = Gen.TERRE
	check("une plage dans un coin : seulement sur la grande carte", Planete.plat_d_un_tenant(coin, 128) == 36 and Planete.plat_d_un_tenant(coin, 64) == 0)
	var miettes := eau.duplicate()
	for k in range(0, 1024, 2):
		@warning_ignore("integer_division")
		miettes[k + (k / 32) % 2] = Gen.TERRE
	check("des îlots ne s'additionnent pas", Planete.plat_d_un_tenant(miettes, 128) == 1)
	# Le site : sur la grande terre, même si une petite île est mieux au bord de l'eau.
	var n := 64
	var t := PackedByteArray()
	t.resize(68 * 68)
	t.fill(1)
	var poser := func(x0: int, z0: int, x1: int, z1: int) -> void:
		for z in range(z0, z1):
			for x in range(x0, x1):
				t[(z + 2) * 68 + x + 2] = 0
	poser.call(27, 27, 38, 38)
	poser.call(42, 14, 64, 64)
	var libre := Monde.choisir_site(t, 68, 2, n, 1, 0)
	var grande := Monde.choisir_site(t, 68, 2, n, 1, 0, true)
	check("le camp évite les petites îles", libre.x < 38 and grande.x >= 42, "%s puis %s" % [libre, grande])
	t.fill(1)
	poser.call(30, 30, 33, 33)
	check("peu de place : au milieu de ce qu'il y a", Monde.choisir_site(t, 68, 2, n, 1, 0, true) == Vector2i(31, 31), str(Monde.choisir_site(t, 68, 2, n, 1, 0, true)))
