extends SceneTree
## Étape 5 de 10_PLANETE_ZOOM_CONTINU.md : plusieurs villes et retour à la planète.
##
## Planète de test (graine 90001, niveau 6, dossier vidé au départ) : ville A fondée depuis la
## planète (enregistrée aussitôt dans le dossier de la planète, résumé noté), 2 jours joués,
## « Retour à la planète » (ville enregistrée, planète rouverte sur son carré, panneau
## « Entrer ») ; ville B fondée ; deux villes marquées ; Tab passe de l'une à l'autre ;
## absence simulée de 5 minutes sur A puis « Entrer » : A rechargée avec 5 jours rattrapés ;
## fiche illisible → aucune ville ; fichier de ville absent → carré libre ; dernière planète.
##     godot --headless --path . -s res://outils/tests/test_villes.gd

const Registre := preload("res://bench/planete/planete_registre.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const GRAINE := 90001
const NIV := 6

var ok := 0
var ko := 0
var t := 0.0
var lance := false
var A := Vector3i(-1, -1, -1)
var B := Vector3i(-1, -1, -1)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"   # pas les villes du joueur
	_vider(Registre.dossier(GRAINE, NIV))
	var p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)
	current_scene = p


## Vide le dossier de la planète de test (ses seuls fichiers, un par un).
func _vider(dos: String) -> void:
	var d := DirAccess.open(dos)
	if d == null:
		return
	for f in d.get_files():
		DirAccess.remove_absolute(dos + f)


func _process(dt: float) -> bool:
	t += dt
	if not lance and t > 0.5:
		lance = true
		_suite()
	if t > 900.0:
		print("TEST délai dépassé")
		quit(1)
	return false


## Attend que cond soit vraie (au plus n images).
func attendre(cond: Callable, n := 20000) -> bool:
	for k in n:
		if cond.call():
			return true
		_zoomer_vers_la_ville()
		await process_frame
	return false


## La caméra ne descend jamais seule : quand une ville se prépare, le « joueur » zoome.
func _zoomer_vers_la_ville() -> void:
	var d = root.get_node_or_null("Descente")
	if d and is_instance_valid(d.planete) and d.etat < 3:
		d.planete._zoom(0.97)


func _jeu_pret(adr: Vector3i) -> bool:
	var g = current_scene
	return g != null and g.name == "GameScene" and g._booted and g._map_type == g.MAP_PLANETE \
		and g._planete.get("face", -1) == adr.x and g._planete.get("x", -1) == adr.y and g._planete.get("y", -1) == adr.z \
		and g._road.count(0) < g._road.size() and not g._loading._active


func _planete_prete() -> bool:
	return current_scene != null and current_scene.name == "Planete" and current_scene.gen != null


func _suite() -> void:
	var p = current_scene
	p.nouvelle_planete(GRAINE, NIV)
	check("planète de test sans ville", p.villes().is_empty())
	# Deux carrés constructibles, éloignés.
	for k in 600:
		var d := Vector3(cos(k * 0.29), 0.2 + 0.4 * sin(k * 0.13), sin(k * 0.29)).normalized()
		var c: Vector3i = p.gen.carre_de(d)
		if p.gen.resume_carre(c.x, c.y, c.z).terre < 55.0:
			continue
		if A.x < 0:
			A = c
		elif c != A and (c.x != A.x or absi(c.y - A.y) + absi(c.z - A.z) > 4):
			B = c
			break
	check("deux carrés constructibles", A.x >= 0 and B.x >= 0, "%s %s" % [A, B])
	# --- Ville A fondée.
	p.choisir(A)
	check("panneau : fonder (carré libre)", p._b_fonder.visible and not p._b_entrer.visible)
	p._choisir_taille(64)
	p.fonder()
	check("A : partie ouverte", await attendre(_jeu_pret.bind(A)))
	var g = current_scene
	await attendre(func(): return Registre.ville(Registre.lire(GRAINE, NIV), A.x, A.y, A.z).size() > 0, 600)
	var fi := Registre.lire(GRAINE, NIV)
	check("A : enregistrée sur la planète dès la fondation", not Registre.ville(fi, A.x, A.y, A.z).is_empty())
	check("A : fichier de la ville dans le dossier de la planète", FileAccess.file_exists(Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z)))
	g._clock.run_days(2)
	var jour_a: int = g._day_index()
	var nom_a: String = g._city_name
	g._ui.open_pause()
	check("pause : bouton « Retour à la planète »", g._ui._btn_planete.visible)
	g._ui.close_pause(true)
	g.retour_planete()
	check("retour : planète rouverte", await attendre(_planete_prete))
	p = current_scene
	check("retour : même planète", p.gen.graine == GRAINE and p.gen.niveau == NIV)
	check("retour : carré de la ville choisi", p._choix == A, str(p._choix))
	check("retour : panneau « Entrer » (et pas « Fonder »)", p._b_entrer.visible and not p._b_fonder.visible)
	var va: Dictionary = Registre.ville(p.fiche, A.x, A.y, A.z)
	check("résumé de A à jour (jour, nom)", int(va.get("jour", -1)) == jour_a and str(va.get("nom", "")) == nom_a, "%s / jour %d" % [va, jour_a])
	check("texte du résumé", p._p_texte.text.find(nom_a) >= 0 and p._p_texte.text.find("hab.") > 0)
	# --- Ville B fondée.
	p.choisir(B)
	check("B : carré libre", p._b_fonder.visible)
	p._choisir_taille(64)
	p.fonder()
	check("B : partie ouverte", await attendre(_jeu_pret.bind(B)))
	g = current_scene
	await attendre(func(): return Registre.ville(Registre.lire(GRAINE, NIV), B.x, B.y, B.z).size() > 0, 600)
	g.retour_planete()
	check("retour de B : planète", await attendre(_planete_prete))
	p = current_scene
	check("deux villes sur la planète", p.villes().size() == 2 and p._nb_villes == 2, "%d" % p.villes().size())
	var vus: Array = []
	p.ville_suivante()
	vus.append(p._choix)
	p.ville_suivante()
	vus.append(p._choix)
	p.ville_suivante()
	vus.append(p._choix)
	check("Tab : passe d'une ville à l'autre, puis revient", vus[0] != vus[1] and vus[2] == vus[0] and (A in vus) and (B in vus), str(vus))
	check("dernière planète = planète de test", Registre.derniere() == [GRAINE, NIV], str(Registre.derniere()))
	# --- Absence simulée de 5 minutes sur A, puis « Entrer ».
	var chemin := Registre.chemin_ville(GRAINE, NIV, A.x, A.y, A.z)
	var txt := FileAccess.get_file_as_string(chemin)
	var rx := RegEx.create_from_string("\"saved_unix\":(\\d+)")
	var m := rx.search(txt)
	var su := int(m.get_string(1))
	txt = txt.replace(m.get_string(0), "\"saved_unix\":%d" % (su - 300))
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	f.store_string(txt)
	f.close()
	p.choisir(A)
	p.entrer()
	check("entrer dans A", await attendre(_jeu_pret.bind(A)))
	g = current_scene
	await attendre(func(): return not g.catchup_last.is_empty(), 3000)
	check("A rechargée (nom)", g._city_name == nom_a)
	check("rattrapage de 5 jours", int(g.catchup_last.get("jours", 0)) == 5 and g._day_index() == jour_a + 5, "%s, jour %d (quitté au jour %d)" % [g.catchup_last.get("jours", 0), g._day_index(), jour_a])
	# --- Fiches abîmées.
	var fp := Registre.chemin_planete(GRAINE, NIV)
	var garde := FileAccess.get_file_as_string(fp)
	var f2 := FileAccess.open(fp, FileAccess.WRITE)
	f2.store_string("{pas du json")
	f2.close()
	check("fiche illisible : aucune ville (pas de plantage)", Registre.lire(GRAINE, NIV).villes.is_empty())
	var f3 := FileAccess.open(fp, FileAccess.WRITE)
	f3.store_string(garde)
	f3.close()
	DirAccess.remove_absolute(Registre.chemin_ville(GRAINE, NIV, B.x, B.y, B.z))
	check("fichier de B disparu : carré redevenu libre", Registre.ville(Registre.lire(GRAINE, NIV), B.x, B.y, B.z).is_empty())
	check("A toujours là", not Registre.ville(Registre.lire(GRAINE, NIV), A.x, A.y, A.z).is_empty())
	print("TEST VILLES : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
