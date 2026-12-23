extends SceneTree
## Système planétaire (suite de 10_PLANETE_ZOOM_CONTINU.md).
##
## Génération : même graine → même système ; étoile, 3 à 5 rocheuses, ceinture, 2 à 3 géantes,
## lunes, comètes ; la planète maison garde la graine et le niveau du système ; orbites
## croissantes et sans chevauchement ; positions continues ; comètes sur leur ellipse.
## Genres : désert presque sans eau, glace (mer gelée), lune sans eau, à cratères.
## Scène : zoom continu de la planète au système entier, aller sur une lune, descendre au
## sol, fonder une ville sur la lune (demande transmise avec système et genre), retour à la
## lune depuis la ville, réouverture du bon système.
##     godot --headless --path . -s res://outils/tests/test_systeme.gd

const Gen := preload("res://bench/planete/planete_gen.gd")
const SystemeGen := preload("res://bench/planete/systeme_gen.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const GRAINE := 90003
const NIV := 6

var ok := 0
var ko := 0
var t := 0.0
var lance := false


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", name, detail])


func frames(n: int) -> void:
	for k in n:
		await process_frame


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


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"   # pas les villes du joueur
	_generation()
	_genres()
	var s0 = SystemeGen.new(GRAINE, NIV)
	for c in s0.corps:
		if SystemeGen.habitable(c):
			_vider(Registre.dossier(int(c.graine), int(c.niveau)))
	var p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)
	current_scene = p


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


func _generation() -> void:
	var a = SystemeGen.new(GRAINE, NIV)
	var b = SystemeGen.new(GRAINE, NIV)
	check("même graine, même système", JSON.stringify(a.corps) == JSON.stringify(b.corps) and JSON.stringify(a.cometes) == JSON.stringify(b.cometes))
	var compte := {"etoile": 0, "rocheuse": 0, "geante": 0, "lune": 0}
	for c in a.corps:
		compte[c.type] += 1
	check("une étoile, en premier", compte.etoile == 1 and a.corps[0].type == "etoile")
	check("3 à 5 rocheuses, 2 à 3 géantes", compte.rocheuse >= 3 and compte.rocheuse <= 5 and compte.geante >= 2 and compte.geante <= 3, str(compte))
	check("des lunes", compte.lune >= 2, "%d" % compte.lune)
	check("2 à 4 comètes", a.cometes.size() >= 2 and a.cometes.size() <= 4)
	var m: Dictionary = a.corps[a.maison]
	check("maison = graine et niveau du système", int(m.graine) == GRAINE and int(m.niveau) == NIV and m.genre == "")
	var autres := true
	var graines := {}
	for i in a.corps.size():
		var c: Dictionary = a.corps[i]
		if SystemeGen.habitable(c) and i != a.maison:
			autres = autres and int(c.graine) >= 100000 and int(c.graine) < 1000000
			graines[int(c.graine) * 10 + int(c.niveau)] = true
	check("autres corps : graines de 100 000 à 999 999, toutes différentes", autres and graines.size() == compte.rocheuse + compte.lune - 1)
	var prec := 0.0
	var croissant := true
	for c in a.corps:
		if int(c.parent) == 0:
			croissant = croissant and float(c.a) > prec * 1.2
			prec = float(c.a)
	check("orbites des planètes croissantes", croissant)
	check("ceinture entre rocheuses et géantes", float(a.ceinture.a0) > _max_a(a, "rocheuse") and float(a.ceinture.a1) < _min_a(a, "geante"))
	var lunes_ok := true
	for c in a.corps:
		if c.type == "lune":
			var pr: Dictionary = a.corps[int(c.parent)]
			lunes_ok = lunes_ok and float(c.a) > (float(pr.rayon) + float(c.rayon)) * 2.0 and float(c.a) > pr.anneau_out * 1.05 and float(c.periode) > 30.0
	check("lunes hors de leur planète et de ses anneaux", lunes_ok)
	check("étoile plus grande que tout", float(a.corps[0].rayon) > GEN_RMAX(a))
	# Positions : continues, distance au parent constante.
	var i_l := _premier(a, "lune")
	var pl: Array = a.position(i_l, 1000.0)
	var pp: Array = a.position(int(a.corps[i_l].parent), 1000.0)
	var dl := SystemeGen.norme(SystemeGen.moins(pl, pp))
	check("lune à sa distance de sa planète", absf(dl - float(a.corps[i_l].a)) < 1.0, "%.0f / %.0f" % [dl, float(a.corps[i_l].a)])
	var saut := SystemeGen.norme(SystemeGen.moins(a.position(a.maison, 1000.0), a.position(a.maison, 1000.1)))
	var v_attendue := TAU * float(m.a) / float(m.periode) * 0.1
	check("mouvement continu (0,1 s)", absf(saut - v_attendue) < v_attendue * 0.01, "%.0f m" % saut)
	check("année de la maison en minutes", float(m.periode) > 60.0 and float(m.periode) < 1800.0, "%.0f s" % float(m.periode))
	var com_ok := true
	for k in a.cometes.size():
		var c: Dictionary = a.cometes[k]
		for tt in [0.0, 37.0, 500.0, 2000.0]:
			var r := SystemeGen.norme(a.position_comete(k, tt))
			com_ok = com_ok and r >= float(c.a) * (1.0 - float(c.e)) * 0.999 and r <= float(c.a) * (1.0 + float(c.e)) * 1.001
	check("comètes sur leur ellipse", com_ok)
	check("indice_de retrouve la maison et une lune", a.indice_de(GRAINE, NIV) == a.maison and a.indice_de(int(a.corps[i_l].graine), int(a.corps[i_l].niveau)) == i_l)
	# Homothétie logarithmique.
	var P = load("res://bench/planete/planete.gd")
	var f1: float = P.facteur(1.0e6)
	var d1: float = 1.0e8 * P.facteur(1.0e8)
	var d2: float = 1.0e9 * P.facteur(1.0e9)
	var f2: float = P.facteur(1.0e9, 1.0e10)
	check("homothétie de la vue d'ensemble : uniforme près du point visé", absf(f2 - P.facteur(3.0e10, 1.0e10)) < 1e-12 and f2 < 1.0)
	check("homothétie : rien sous 4 000 km, ordre des distances gardé", f1 == 1.0 and d2 > d1 and d1 > 4.0e6 and d2 < 1.5e8, "%.0f %.0f" % [d1, d2])


func GEN_RMAX(a) -> float:
	var m := 0.0
	for i in range(1, a.corps.size()):
		m = maxf(m, float(a.corps[i].rayon))
	return m


func _premier(a, type: String) -> int:
	for i in a.corps.size():
		if a.corps[i].type == type:
			return i
	return -1


func _max_a(a, type: String) -> float:
	var m := 0.0
	for c in a.corps:
		if c.type == type:
			m = maxf(m, float(c.a))
	return m


func _min_a(a, type: String) -> float:
	var m := INF
	for c in a.corps:
		if c.type == type:
			m = minf(m, float(c.a))
	return m


func _part_terre(g, n := 600) -> float:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var terre := 0
	for k in n:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		if g.altitude(d) >= 0.0:
			terre += 1
	return terre / float(n)


func _genres() -> void:
	var tel = Gen.new(777, 6)
	var tel2 = Gen.new(777, 6, "tellurique")
	check("genre « tellurique » = planète d'avant", tel2.genre == "" and tel.altitude(Vector3(0.3, 0.5, 0.8).normalized()) == tel2.altitude(Vector3(0.3, 0.5, 0.8).normalized()))
	var de = Gen.new(123456, 6, "desert")
	var gl = Gen.new(123457, 6, "glace")
	var lu = Gen.new(123458, 5, "lune")
	var pd := _part_terre(de)
	var pl := _part_terre(lu)
	check("désert : plus de 85 % de terres", pd > 0.85, "%d %%" % int(pd * 100))
	check("lune : aucune eau", pl == 1.0, "%d %%" % int(pl * 100))
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var gel := 0
	var mer := 0
	var hmin := INF
	var hmax := -INF
	for k in 600:
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		var h: float = gl.altitude(d)
		if h < 0.0:
			mer += 1
			if gl.couleur(d, h).a == 1.0 and gl.couleur(d, h).b > 0.6:
				gel += 1
		var hl: float = lu.altitude(d)
		hmin = minf(hmin, hl)
		hmax = maxf(hmax, hl)
	check("glace : mers gelées (blanc-bleu)", mer > 0 and gel == mer, "%d / %d" % [gel, mer])
	check("lune : relief à cratères (écart > 1 500 m)", hmax - hmin > 1500.0, "%.0f m" % (hmax - hmin))
	check("biomes nommés selon le genre", de.biome(Vector3.UP) in ["désert", "massif rocheux", "lac salé"] and lu.biome(Vector3.UP) in ["plaine lunaire", "hautes terres"])
	var lu2 = Gen.new(123458, 5, "lune")
	check("lune : même graine, même relief", lu.altitude(Vector3(0.1, 0.9, 0.2).normalized()) == lu2.altitude(Vector3(0.1, 0.9, 0.2).normalized()))


func _ints(a) -> Array:
	var out := []
	if typeof(a) == TYPE_ARRAY:
		for x in a:
			out.append(int(x))
	return out


func _jeu_pret() -> bool:
	var g = current_scene
	return g != null and g.name == "GameScene" and g._booted and g._map_type == g.MAP_PLANETE and not g._loading._active \
		and g._road.count(0) < g._road.size()


func _planete_prete() -> bool:
	return current_scene != null and current_scene.name == "Planete" and current_scene.gen != null and current_scene.sys != null


func _suite() -> void:
	var p = current_scene
	p.nouvelle_planete(GRAINE, NIV)
	await frames(3)
	check("planète ouverte dans son système", p.sys != null and p.sys.graine == GRAINE and p._foc == p.sys.maison and p.gen.graine == GRAINE)
	check("autres corps : un nœud chacun", p._noeuds.size() == p.sys.corps.size() and not p._noeuds[p._foc].visible)
	# Maillages lointains cuits au fil des images.
	var nb_roche := 0
	for c in p.sys.corps:
		if c.type == "rocheuse" or c.type == "lune":
			nb_roche += 1
	check("maillages des rocheuses et lunes cuits", await attendre(func(): return p.nb_cuits() == nb_roche, 400), "%d / %d" % [p.nb_cuits(), nb_roche])
	# Zoom continu jusqu'au système entier.
	var R: float = p.gen.rayon
	p.viser(Vector3(0.3, 0.5, 0.8), R * 3.2)
	await frames(5)
	check("près de la planète : vue de la planète", p._s2 < 0.01)
	for k in 60:
		p._zoom(1.35)
	await frames(80)
	check("zoom arrière : vue d'ensemble", p._s2 > 0.99 and p._recul > p.sys.taille(), "recul %.0f km" % (p._recul / 1000.0))
	var loin := 0.0
	for nd in p._noeuds:
		loin = maxf(loin, nd.position.length())
	check("caméra à l'origine, corps dans les bornes du rendu", p._cam.position == Vector3.ZERO and p._cam.far > loin, "far %.0f km, corps au plus à %.0f km" % [p._cam.far / 1000.0, loin / 1000.0])
	var e0: Vector3 = p._ecran_corps(0)
	check("étoile visible à l'écran", e0.z > 0.0 and Rect2(Vector2.ZERO, root.get_viewport().get_visible_rect().size).has_point(Vector2(e0.x, e0.y)), str(e0))
	check("clic sur l'étoile : étoile trouvée", p.corps_sous(Vector2(e0.x, e0.y)) == 0)
	# Comètes : à leur place à l'écran, queue visible près de l'étoile et opposée à elle.
	var cd: Dictionary = p.sys.cometes[0]
	var m := fposmod(float(cd.phase) / TAU + fmod(p._temps / float(cd.periode), 1.0), 1.0)
	p._avance += (1.0 - m) * float(cd.periode)
	await frames(3)
	var no: Node3D = p._cometes[0]
	var att: Array = p.sys.position_comete(0, p._temps)
	var ec: Vector3 = (no.global_position - p._noeuds[0].position) / p._noeuds[0].scale.x
	var va := Vector3(float(att[0]), float(att[1]), float(att[2]))
	check("comète placée sur son orbite", ec.distance_to(va) < va.length() * 0.02, "%.0f km d'écart" % (ec.distance_to(va) / 1000.0))
	var queue: Node3D = no.get_child(1)
	check("comète près de l'étoile : longue queue à l'opposé", queue.visible and queue.scale.y > 5.0e7 and no.basis.y.normalized().dot(va.normalized()) > 0.99, "%.0f km" % (queue.scale.y / 1000.0))
	# Vers une géante, puis vers une lune.
	var i_g := _premier(p.sys, "geante")
	p.aller_vers(i_g)
	check("transition vers la géante", await attendre(func(): return not p.en_transition(), 400) and p._vise == i_g)
	var eg: Vector3 = p._ecran_corps(i_g)
	check("géante au centre de l'écran", Vector2(eg.x, eg.y).distance_to(root.get_viewport().get_visible_rect().size * 0.5) < 40.0, str(eg))
	var i_l := -1
	for i in p.sys.corps.size():
		if p.sys.corps[i].type == "lune" and int(p.sys.corps[i].niveau) == 5:
			i_l = i
			break
	p.aller_vers(i_l)
	check("transition vers la lune", await attendre(func(): return not p.en_transition(), 400))
	check("lune au premier plan", p._foc == i_l and p._vise == -1 and p.gen.genre == "lune" and p.gen.graine == int(p.sys.corps[i_l].graine), "%d %s" % [p._foc, p.gen.genre])
	check("lune : sa vue lointaine cachée, la maison visible", not p._noeuds[i_l].visible and p._noeuds[p.sys.maison].visible)
	# Descente au sol de la lune.
	var d := Vector3(0.2, 0.6, 0.77).normalized()
	for r in [p.gen.rayon * 0.7, 20000.0, 2500.0, 200.0]:
		p.viser(d, r, 0.4)
		await frames(3)
		await attendre(func(): return p.en_attente() == 0, 600)
		await frames(3)
	check("au sol de la lune : plus de tuile en attente", p.en_attente() == 0 and p._s2 == 0.0)
	var alt: float = p._off.length()
	check("au sol de la lune : caméra proche du sol", alt < 400.0, "%.0f m" % alt)
	var bas := [-p._cam_abs[0] * 1000.0, -p._cam_abs[1] * 1000.0, -p._cam_abs[2] * 1000.0]
	var haut := [p._cam_abs[0] * 1000.0, p._cam_abs[1] * 1000.0, p._cam_abs[2] * 1000.0]
	check("corps derrière la lune : marqueur caché", p.cache_par_foyer(bas) and not p.cache_par_foyer(haut))
	# Fonder une ville sur la lune.
	var c: Vector3i = p.gen.carre_de(d)
	p.choisir(c)
	check("lune : carré libre, bouton « Fonder »", p._b_fonder.visible)
	p._choisir_taille(64)
	var graine_l: int = p.gen.graine
	p.fonder()
	check("ville sur la lune : partie ouverte", await attendre(_jeu_pret))
	var g = current_scene
	check("partie : genre lune et système gardés", str(g._planete.get("genre")) == "lune" and g._planete.get("systeme") == [GRAINE, NIV], str(g._planete))
	check("partie : terrain lunaire (pas d'eau)", g._pgen != null and g._pgen.genre == "lune")
	var fi := Registre.lire(graine_l, 5)
	await attendre(func(): return Registre.ville(Registre.lire(graine_l, 5), c.x, c.y, c.z).size() > 0, 600)
	fi = Registre.lire(graine_l, 5)
	check("fiche de la lune : système noté", _ints(fi.get("systeme", [])) == [GRAINE, NIV] and str(fi.get("genre")) == "lune", str(fi.get("systeme")))
	check("dernière planète = la lune", Registre.derniere() == [graine_l, 5], str(Registre.derniere()))
	# Ancienne adresse (sans système ni genre) : la planète est la maison de son système.
	var v: Dictionary = g._planete_valide({"graine": 1, "niveau": 6, "face": 0, "x": 3, "y": 4})
	check("ancienne adresse : genre vide, système = la planète", v.get("genre") == "" and v.get("systeme") == [1, 6], str(v))
	var v2: Dictionary = g._planete_valide({"graine": 1, "niveau": 6, "face": 0, "x": 3, "y": 4, "genre": "xyz", "systeme": [5, 99]})
	check("genre ou système faux : valeurs par défaut", v2.get("genre") == "" and v2.get("systeme") == [1, 6], str(v2))
	g.retour_planete()
	check("retour : système rouvert", await attendre(_planete_prete))
	p = current_scene
	check("retour : la lune au premier plan, dans le bon système", p.sys.graine == GRAINE and p.gen.graine == graine_l and p.gen.genre == "lune" and p._choix == c, "%d %d %s" % [p.sys.graine, p.gen.graine, p._choix])
	# Réouverture par la fiche seule (sans demande) : même système.
	p.ouvrir(graine_l, 5)
	check("réouverture par la fiche : bon système", p.sys.graine == GRAINE and p.gen.genre == "lune")
	print("TEST SYSTEME : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
