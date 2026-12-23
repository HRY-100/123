extends SceneTree
## Sol réel du système solaire et terraformation (§16 de 10_PLANETE_ZOOM_CONTINU.md).
##     godot --headless --path . -s res://outils/tests/test_sol_reel.gd
## Écrit dans user://planetes_tests/ (corps Mars niveau 7 et Lune niveau 5).

const Gen := preload("res://bench/planete/planete_gen.gd")
const Terra := preload("res://bench/planete/planete_terra.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Echanges := preload("res://bench/planete/planete_echanges.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
var ok := 0
var ko := 0
var g
var lance := false
var t := 0.0
var carre: Vector3i


func check(nom: String, bon: bool, detail := "") -> void:
	ok += int(bon)
	ko += int(not bon)
	print("  %s %s%s" % ["ok   " if bon else "ÉCHEC", nom, " : " + detail if detail != "" else ""])


func ll(la: float, lo: float) -> Vector3:
	var a := deg_to_rad(la)
	var o := deg_to_rad(lo)
	return Vector3(cos(a) * sin(o), sin(a), cos(a) * cos(o))


func _initialize() -> void:
	load("res://bench/planete/planete_registre.gd").racine = "user://planetes_tests/"   # pas les villes du joueur
	_cartes()
	_place()
	_terra()
	# Ville sur la Lune, zone non terraformée.
	var gl = Gen.new(Gen.SOL + 3, 5)
	carre = gl.carre_de(ll(-20.0, -15.0))
	Registre.ecrire({"graine": gl.graine, "niveau": 5, "villes": {}, "vue": {}})
	Lien.demande = {"action": "fonder", "graine": gl.graine, "niveau": 5, "face": carre.x, "x": carre.y, "y": carre.z, "taille": 64,
		"nom": "Base", "genre": gl.genre, "sol": gl.version, "systeme": [Gen.SOL, 8]}
	g = load("res://bench/game_scene.tscn").instantiate()
	root.add_child(g)


func _cartes() -> void:
	var lus := 0
	for k in 12:
		lus += int(Gen.new(Gen.SOL + k, 5).sol_reel())
	check("12 sols réels lus", lus == 12, str(lus))
	var m = Gen.new(Gen.SOL + 4, 7)
	check("Mars : Olympus plus haut que Tharsis, Hellas en creux", m.altitude(ll(18.6, -134.0)) > 2400.0 and m.altitude(ll(-42.0, 70.0)) < 500.0,
		"%d m, %d m" % [m.altitude(ll(18.6, -134.0)), m.altitude(ll(-42.0, 70.0))])
	check("Mars : Syrtis sombre, Arabia claire, calotte au nord", m.teinte(ll(8.0, 70.0)).get_luminance() + 0.1 < m.teinte(ll(20.0, 20.0)).get_luminance()
		and m.biome(ll(88.0, 0.0)) == "calotte de glace")
	var l = Gen.new(Gen.SOL + 3, 5)
	check("Lune : mer des Pluies, hautes terres du sud", l.biome(ll(35.0, -17.0)) == "mer lunaire" and l.biome(ll(-43.0, -11.0)) == "hautes terres")
	var e = Gen.new(Gen.SOL, 8)
	check("Terre : Himalaya et Andes hauts, Pays-Bas bas", e.altitude(ll(28.0, 87.0)) > 1500.0 and e.altitude(ll(-15.0, -71.0)) > 1200.0 and e.altitude(ll(52.3, 5.5)) < 40.0,
		"%d, %d, %d m" % [e.altitude(ll(28.0, 87.0)), e.altitude(ll(-15.0, -71.0)), e.altitude(ll(52.3, 5.5))])
	check("Titan : Kraken Mare liquide", Gen.new(Gen.SOL + 9, 6).altitude(ll(68.0, 50.0)) < 0.0)
	# Le sol a la couleur de l'image vue de l'espace.
	var P = load("res://bench/planete/planete.gd")
	var pire := 0.0
	for n in {"mars": 4, "lune": 3, "io": 5, "ganymede": 7}:
		var im: Image = load(P.chemin_image(n)).get_image()
		if im.is_compressed():
			im.decompress()
		im.resize(256, 128, Image.INTERPOLATE_LANCZOS)
		var ge = Gen.new(Gen.SOL + {"mars": 4, "lune": 3, "io": 5, "ganymede": 7}[n], 5)
		var som := 0.0
		for k in 200:
			var la := -60.0 + (k * 37 % 120)
			var lo := -180.0 + (k * 101 % 360)
			var a: Color = ge.teinte(ll(la, lo))
			var b := im.get_pixel(int((lo + 180.0) / 360.0 * 255.0), int((90.0 - la) / 180.0 * 127.0))
			som += absf(a.get_luminance() - b.get_luminance())
		pire = maxf(pire, som / 200.0)
	check("couleur du sol = image vue de l'espace", pire < 0.06, "écart moyen %.3f" % pire)


func _place() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for q in [[0, 8, "Terre"], [3, 5, "Lune"], [4, 7, "Mars"]]:
		var ge = Gen.new(Gen.SOL + q[0], q[1])
		var bons := 0
		var n := 0
		while n < 25:
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			if ge.altitude(d) < 0.0:
				continue
			var a: Vector3i = ge.carre_de(d)
			n += 1
			bons += int(ge.resume_carre(a.x, a.y, a.z).terre > 60.0)
		check("%s : de la place pour bâtir" % q[2], bons >= 13, "%d carrés sur 25 à plus de 60 %%" % bons)


func _terra() -> void:
	var m = Gen.new(Gen.SOL + 4, 7)
	var a: Vector3i = m.carre_de(ll(-5.0, 20.0))
	var d: Vector3 = m.centre_carre(a.x, a.y, a.z)
	var f := {"graine": m.graine, "niveau": 7, "villes": {}, "vue": {}}
	check("Mars inhabitable, Terre habitable", not m.habitable() and Gen.new(Gen.SOL, 8).habitable())
	check("sans terraformation : sol nu", not m.aspect(d, Terra.terraformee(f, m, d)).vert)
	check("sans ville : refusé", Terra.refus(f, m, a, false) != "")
	var k := Echanges.cle_v(a)
	f.villes[k] = {"nom": "A", "face": a.x, "x": a.y, "y": a.z, "argent": 30000}
	check("zone possible, planète trop chère", Terra.refus(f, m, a, false) == "" and Terra.refus(f, m, a, true) != "", Terra.refus(f, m, a, true))
	Terra.appliquer(f, m, a, false)
	check("zone verte", m.aspect(d, Terra.terraformee(f, m, d)).vert)
	check("reste de Mars nu", not Terra.terraformee(f, m, ll(40.0, -100.0)))
	check("coût dû par la ville", Terra.disponible(f, k) == 5000, str(Terra.disponible(f, k)))
	check("pas deux fois la même zone", Terra.refus(f, m, a, false) != "")
	check("fiche relue du disque", Registre.ecrire(f) and Terra.terraformee(Registre.lire(m.graine, 7), m, d))
	var at := Registre.prendre_attente(m.graine, 7, a.x, a.y, a.z)
	check("coût pris une seule fois", at.terra == 25000.0 and Registre.prendre_attente(m.graine, 7, a.x, a.y, a.z).terra == 0.0)
	f = Registre.lire(m.graine, 7)
	f.villes[k].argent = 9000000
	Terra.appliquer(f, m, a, true)
	check("planète entière verte", Terra.terraformee(f, m, ll(40.0, -100.0)))


func _process(dt: float) -> bool:
	t += dt
	if not lance and g and g._booted and g._map_type == g.MAP_PLANETE and not g._loading._root.visible:
		lance = true
		_ville()
	if t > 200.0:
		print("TEST délai dépassé")
		quit(1)
	return false


func _noeuds(nom: String) -> int:
	return g._terrain_root.find_children(nom + "*", "", true, false).size()


func _ville() -> void:
	for i in 5:
		await process_frame
	check("ville lunaire : sol nu, ciel noir", g._sol_nu and float(g._ciel.get("vide", 0.0)) == 1.0)
	check("ni arbre ni buisson", _noeuds("Foret") == 0 and _noeuds("Buissons") == 0)
	check("nouvelle ville : sol réel noté", int(g._planete.get("sol", 0)) == Gen.VERSION)
	var sans: Dictionary = g._planete_valide({"graine": Gen.SOL + 3, "niveau": 5, "face": 0, "x": 1, "y": 1})
	check("ville d'avant : ancien sol gardé", int(sans.get("sol", 0)) == 1)
	var avant: PackedByteArray = g._terrain.duplicate()
	var f := Registre.lire(Gen.SOL + 3, 5)
	f["terra"] = {"tout": false, "zones": [Echanges.cle_v(carre)]}
	Registre.ecrire(f)
	await g._generate_terrain()
	check("terraformée : végétation et ciel bleu", not g._sol_nu and g._ciel.is_empty() and _noeuds("Foret") > 0)
	check("terraformer ne change pas le terrain à bâtir", g._terrain == avant)
	print("TEST SOL REEL : %d réussis, %d échecs" % [ok, ko])
	quit(1 if ko > 0 else 0)
