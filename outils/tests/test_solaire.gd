extends SceneTree
## Mode « Système solaire » : corps, ordre des tailles et des distances, vrais continents de la
## Terre, corps secs, ville fondée sur Mars puis retour, réouverture du bon système.
##     godot --headless --path . -s res://outils/tests/test_solaire.gd

const Gen := preload("res://bench/planete/planete_gen.gd")
const SystemeGen := preload("res://bench/planete/systeme_gen.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const Lien := preload("res://bench/planete/planete_lien.gd")
const RAYONS := {"Soleil": 696000, "Jupiter": 71492, "Saturne": 60268, "Uranus": 25559, "Neptune": 24764, "Terre": 6371,
	"Vénus": 6052, "Mars": 3390, "Ganymède": 2634, "Titan": 2575, "Mercure": 2440, "Callisto": 2410, "Io": 1822,
	"Lune": 1737, "Europe": 1561, "Triton": 1353, "Pluton": 1188}

const Eph := preload("res://bench/planete/ephemerides.gd")
# Longitude et latitude écliptiques J2000 (°), distance (UA) : bibliothèque astronomy-engine,
# indépendante du jeu. Septembre 2001, 22 décembre 2026, janvier 2046.
const REFS := {
	1000000000.0: {"Mercure": [255.952, -3.260, 0.4667], "Vénus": [89.271, 0.742, 0.7197], "Terre": [346.443, 0.000, 1.0072], "Mars": [314.957, -1.843, 1.3893], "Jupiter": [90.940, -0.215, 5.1295], "Saturne": [68.292, -1.769, 9.0763], "Uranus": [323.098, -0.723, 19.9789], "Neptune": [307.604, 0.131, 30.0994], "Pluton": [254.520, 10.224, 30.4207], "Lune": [55.768, -3.067, 0.0026]},
	1797958800.0: {"Mercure": [252.842, -2.922, 0.4663], "Vénus": [126.384, 2.593, 0.7185], "Terre": [90.481, -0.004, 0.9837], "Mars": [124.324, 1.783, 1.6407], "Jupiter": [137.693, 0.787, 5.3331], "Saturne": [13.634, -2.449, 9.4095], "Uranus": [63.599, -0.138, 19.4261], "Neptune": [3.152, -1.380, 29.8767], "Pluton": [304.580, -4.349, 35.6686], "Lune": [71.220, 4.807, 0.0024]},
	2400000000.0: {"Mercure": [306.700, -6.860, 0.4282], "Vénus": [130.195, 2.735, 0.7184], "Terre": [119.206, -0.005, 0.9839], "Mars": [167.588, 1.628, 1.6626], "Jupiter": [349.548, -1.218, 4.9766], "Saturne": [254.996, 1.554, 10.0240], "Uranus": [148.567, 0.744, 18.3382], "Neptune": [45.490, -1.766, 29.8125], "Pluton": [332.831, -11.775, 40.5050], "Lune": [81.952, 4.103, 0.0025]},
}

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
	_corps()
	_terre()
	_secs()
	_ephemerides()
	_images()
	Lien.demande = {"action": "solaire"}
	var p = (load("res://bench/planete/planete.tscn") as PackedScene).instantiate()
	root.add_child(p)
	current_scene = p


func _process(dt: float) -> bool:
	t += dt
	if not lance and t > 0.5:
		lance = true
		_suite()
	if t > 900.0:
		print("TEST délai dépassé")
		quit(1)
	return false


static func ll(lat: float, lon: float) -> Vector3:
	var a := deg_to_rad(lat)
	var o := deg_to_rad(lon)
	return Vector3(cos(a) * sin(o), sin(a), cos(a) * cos(o))


func _corps() -> void:
	var s = SystemeGen.new(Gen.SOL, 8)
	var par := {}
	for c in s.corps:
		par[c.nom] = c
	check("17 corps, tous nommés", s.corps.size() == 17 and par.size() == 17 and par.has_all(RAYONS.keys()))
	var ordre := true
	for a in RAYONS:
		for b in RAYONS:
			if RAYONS[a] > RAYONS[b] and float(par[a].rayon) < float(par[b].rayon):
				ordre = false
				print("  taille inversée : ", a, " / ", b)
	check("tailles : aucune inversion", ordre)
	var prec := 0.0
	var croit := true
	for p in SystemeGen.PLANETES:
		croit = croit and float(par[p[0]].a) > prec
		prec = float(par[p[0]].a)
	check("distances au Soleil dans l'ordre", croit)
	check("ceinture entre Mars et Jupiter", float(s.ceinture.a0) > float(par["Mars"].a) and float(s.ceinture.a1) < float(par["Jupiter"].a))
	check("année de Mars = 1,88 année terrestre", absf(float(par["Mars"].periode) / float(par["Terre"].periode) - 1.88) < 0.01)
	var lunes := true
	for c in s.corps:
		if c.type == "lune":
			var q: Dictionary = s.corps[int(c.parent)]
			lunes = lunes and float(c.a) > (float(q.rayon) + float(c.rayon)) * 1.5 and float(c.a) > float(q.anneau_out)
	check("lunes hors de leur planète et des anneaux", lunes)
	check("Mercure hors du Soleil", float(par["Mercure"].a) > float(par["Soleil"].rayon) * 5.0)
	check("la Lune tourne autour de la Terre", s.corps[int(par["Lune"].parent)].nom == "Terre" and s.corps[s.maison].nom == "Terre")
	var graines := {}
	for c in s.corps:
		if SystemeGen.habitable(c):
			graines[int(c.graine)] = true
			if int(c.graine) < Gen.SOL or s.indice_de(int(c.graine), int(c.niveau)) < 0:
				check("graine réservée : " + c.nom, false)
	check("12 corps solides où fonder, graines réservées et distinctes", graines.size() == 12)


func _terre() -> void:
	var g = Gen.new(Gen.SOL, 8)
	check("données des côtes lues", g.terre)
	var bons := 0
	var lieux := {"Paris": [48.8, 2.3, 1], "centre Sahara": [23.0, 10.0, 1], "Brasilia": [-15.8, -47.9, 1], "Moscou": [55.7, 37.6, 1],
		"Delhi": [28.6, 77.2, 1], "Alice Springs": [-23.7, 133.9, 1], "Kansas": [38.5, -98.0, 1], "Antarctique": [-85.0, 20.0, 1],
		"Groenland": [72.0, -40.0, 1], "Madagascar": [-19.0, 46.7, 1], "Atlantique nord": [40.0, -40.0, 0], "Pacifique": [0.0, -150.0, 0],
		"Pacifique 180": [10.0, 180.0, 0], "océan Indien": [-20.0, 80.0, 0], "Méditerranée": [34.5, 19.0, 0], "golfe du Mexique": [25.0, -90.0, 0],
		"mer du Japon": [40.0, 135.0, 0], "océan Arctique": [89.0, 0.0, 0]}
	for k in lieux:
		var v: Array = lieux[k]
		if (g.altitude(ll(v[0], v[1])) >= 0.0) == (v[2] == 1):
			bons += 1
		else:
			print("  lieu faux : ", k)
	check("18 lieux connus, terre ou mer", bons == lieux.size(), "%d / %d" % [bons, lieux.size()])
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var n := 0
	for k in 4000:
		if g.altitude(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()) >= 0.0:
			n += 1
	check("part des terres 26 à 32 % (réel : 29 %)", n / 40.0 > 26.0 and n / 40.0 < 32.0, "%.1f %%" % (n / 40.0))
	var des := 0
	for lo in [-8.0, -4.0, 0.0, 4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0]:
		if g.biome(ll(23.0, lo)) == "désert":
			des += 1
	check("Sahara : désert sur au moins 7 points de 10 (le reste en altitude)", des >= 7, "%d / 10" % des)
	check("Congo et Amazonie : pas de désert", g.biome(ll(0.0, 22.0)) != "désert" and g.biome(ll(-3.0, -62.0)) != "désert", g.biome(ll(0.0, 22.0)) + ", " + g.biome(ll(-3.0, -62.0)))
	check("Antarctique : glacier", g.biome(ll(-85.0, 20.0)) == "glacier", g.biome(ll(-85.0, 20.0)))
	# La couture à 180° ne fait pas de marche.
	var saut := absf(g.cote(ll(66.5, 179.999)) - g.cote(ll(66.5, -179.999)))
	check("pas de couture à 180° de longitude", saut < 0.02, "%.4f°" % saut)


func _secs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 6
	var mouilles := []
	var trop := []
	for s in Gen.SOLAIRES:
		if s == Gen.SOL:
			continue
		var g = Gen.new(s, 5)
		var eau := 0
		for k in 300:
			var h: float = g.altitude(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
			if h < 0.0:
				eau += 1
			if h > g.relief_max():
				trop.append(s)
		if eau > 0:
			mouilles.append(s)
	check("aucun liquide, sauf éventuellement sur Titan", mouilles.is_empty() or mouilles == [Gen.SOL + 9], str(mouilles))
	check("altitudes sous le maximum annoncé", trop.is_empty(), str(trop))
	check("le genre vient de la table, pas de l'appelant", Gen.new(Gen.SOL + 4, 7, "lune").genre == "desert")
	check("air : Mars oui, Lune et Europe non", Gen.new(Gen.SOL + 4, 7).air and not Gen.new(Gen.SOL + 3, 5).air and not Gen.new(Gen.SOL + 6, 5).air)


static func _vue(lon: float, lat: float) -> Vector3:
	var o := deg_to_rad(lon)
	var a := deg_to_rad(lat)
	return Vector3(cos(a) * cos(o), sin(a), -cos(a) * sin(o))


static func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## Point de la Terre où le Soleil est au zénith : [latitude, longitude].
static func _zenith(t: float) -> Array:
	var d := -_v(Eph.vers_corps(Eph.axes("Terre", t), Eph.planete("Terre", t))).normalized()
	return [rad_to_deg(asin(d.y)), rad_to_deg(atan2(d.x, d.z))]


func _ephemerides() -> void:
	var pire := 0.0
	var pired := 0.0
	for t0 in REFS:
		for nom in REFS[t0]:
			var r: Array = REFS[t0][nom]
			var v: Array = Eph.lune(t0) if nom == "Lune" else Eph.planete(nom, t0)
			pire = maxf(pire, rad_to_deg(_v(v).normalized().angle_to(_vue(r[0], r[1]))))
			if nom != "Lune":
				pired = maxf(pired, absf(SystemeGen.norme(v) / float(r[2]) - 1.0))
	check("planètes et Lune à leur vraie place (3 dates, écart < 0,2°)", pire < 0.2, "%.3f°" % pire)
	check("vraies distances au Soleil (écart < 0,3 %)", pired < 0.003, "%.3f %%" % (pired * 100.0))
	var ps := float(Time.get_unix_time_from_datetime_string("2026-12-21T20:50:00"))
	var pe := float(Time.get_unix_time_from_datetime_string("2026-06-21T08:25:00"))
	check("saisons : Soleil au zénith des tropiques aux solstices", absf(_zenith(ps)[0] + 23.44) < 0.05 and absf(_zenith(pe)[0] - 23.44) < 0.05, "%.2f° / %.2f°" % [_zenith(ps)[0], _zenith(pe)[0]])
	var midi := float(Time.get_unix_time_from_datetime_string("2026-12-25T12:00:00"))
	check("midi TU : Soleil au-dessus de Greenwich ; 18 h : 90° plus à l'ouest", absf(_zenith(midi)[1]) < 0.5 and absf(_zenith(midi + 21600.0)[1] + 90.0) < 0.5, "%.2f°, %.2f°" % [_zenith(midi)[1], _zenith(midi + 21600.0)[1]])
	var ec := float(Time.get_unix_time_from_datetime_string("2027-08-02T10:07:00"))
	var angl := rad_to_deg((-_v(Eph.planete("Terre", ec))).normalized().angle_to(_v(Eph.lune(ec))))
	check("éclipse du 2 août 2027 : Lune devant le Soleil", angl < 0.5, "%.2f°" % angl)
	var hal := SystemeGen.norme(Eph.comete("Halley", float(Time.get_unix_time_from_datetime_string("1986-02-09T12:00:00"))))
	check("Halley au plus près du Soleil le 9 février 1986", absf(hal - 0.586) < 0.01, "%.3f UA" % hal)
	var pireo := 0.0
	for nom in Eph.ROTATIONS:
		var m := Eph.base(Eph.axes(nom, 1.8e9))
		pireo = maxf(pireo, absf(m.determinant() - 1.0) + absf(m.x.dot(m.y)) + absf(m.y.dot(m.z)))
	check("axes de tous les corps : repères droits", pireo < 1e-5)
	var face := 0.0
	for k in 60:
		var tk := 1.8e9 + k * 86400.0
		face = maxf(face, rad_to_deg((-_v(Eph.lune(tk))).angle_to(Eph.base(Eph.axes("Lune", tk)).z)))
	check("la Lune montre toujours la même face", face < 11.0, "balancement %.1f°" % face)
	var s = SystemeGen.new(Gen.SOL, 8)
	var d0: Array = s.positions(1.8e9)
	var q := _v(Eph.planete("Mars", 1.8e9)).normalized()
	check("échelle resserrée : direction gardée", rad_to_deg(q.angle_to(_v(d0[s.indice_de(Gen.SOL + 4, 7)]).normalized())) < 0.05)


## Images de la Terre : lumières là où il y a de vraies villes, mers et continents à leur place.
func _images() -> void:
	var t0 = load("res://textures/planete/terre_masques.png")
	check("images de la Terre présentes", t0 != null and load("res://textures/planete/terre_jour.jpg") != null)
	var im: Image = t0.get_image()
	var lire := func(la: float, lo: float, r: float) -> Color:   # maximum autour du point (degrés)
		var m := Color(0, 0, 0)
		for j in range(-4, 5):
			for i in range(-4, 5):
				var c := im.get_pixel(int(fposmod((lo + i * r / 4.0 + 180.0) / 360.0, 1.0) * im.get_width()), int((90.0 - la - j * r / 4.0) / 180.0 * im.get_height()))
				m = Color(maxf(m.r, c.r), maxf(m.g, c.g), maxf(m.b, c.b))
		return m
	var bons := 0
	for v in [[48.86, 2.35], [40.7, -74.0], [35.7, 139.7], [30.05, 31.25], [-23.5, -46.6], [28.6, 77.2], [55.75, 37.6]]:
		bons += 1 if lire.call(v[0], v[1], 0.4).r > 0.5 else 0
	check("monde réel : 7 grandes villes allumées", bons == 7, "%d / 7" % bons)
	var noirs := 0
	for v in [[23.0, 12.0], [30.0, -40.0], [-75.0, 90.0], [72.0, -40.0], [-25.0, 80.0], [-5.0, -66.0]]:
		noirs += 1 if lire.call(v[0], v[1], 0.4).r < 0.02 else 0
	check("monde réel : ni désert, ni mer, ni glace allumés", noirs == 6, "%d / 6" % noirs)
	# Nuages : pas d'aplat gris à bord net (faux continents) : peu de sauts brusques depuis zéro.
	var sauts := 0
	for j in range(400, 1648, 4):
		for i in range(0, 4095, 4):
			var a := im.get_pixel(i, j).g
			var b := im.get_pixel(i + 1, j).g
			sauts += 1 if minf(a, b) < 0.004 and maxf(a, b) > 0.15 else 0
	check("nuages sans bords découpés", sauts < 20, "%d sauts (192 sur l'ancienne image)" % sauts)
	# Vraies cartes : un repère clair et un repère sombre connus par corps [lat, lon].
	var P = load("res://bench/planete/planete.gd")
	var manque := []
	for n in P.IMAGES:
		if P.chemin_image(P.IMAGES[n][0]) == "":
			manque.append(n)
	check("16 corps avec leur carte", P.IMAGES.size() == 16 and manque.is_empty(), str(manque))
	var rep := {"lune": [[-43.3, -11.4], [35.0, -17.0]], "mars": [[87.0, 0.0], [8.0, 70.0]], "pluton": [[25.0, 177.0], [-8.0, 105.0]],
		"callisto": [[15.0, -56.0], [5.0, 60.0]], "ganymede": [[-39.0, 160.0], [35.0, -140.0]]}
	var faux := []
	for n in rep:
		var ima: Image = load(P.chemin_image(n)).get_image()
		if ima.is_compressed():
			ima.decompress()
		var moy := func(q: Array) -> float:
			var t := 0.0
			for j in range(-6, 7, 3):
				for i in range(-6, 7, 3):
					t += ima.get_pixel(posmod(int((q[1] + 180.0) / 360.0 * ima.get_width()) + i, ima.get_width()), clampi(int((90.0 - q[0]) / 180.0 * ima.get_height()) + j, 0, ima.get_height() - 1)).get_luminance()
			return t / 25.0
		if moy.call(rep[n][0]) < moy.call(rep[n][1]) + 0.08:
			faux.append("%s %.2f %.2f" % [n, moy.call(rep[n][0]), moy.call(rep[n][1])])
	check("cartes à l'endroit (Tycho, calotte de Mars, Spoutnik…)", faux.is_empty(), str(faux))
	check("masque de l'eau à l'endroit", lire.call(0.0, -30.0, 0.1).b > 0.9 and lire.call(23.0, 10.0, 0.1).b < 0.1)


func _suite() -> void:
	var p = current_scene
	check("menu : ouvert sur la Terre", p.sys.solaire and p.gen.terre and p.sys.corps[p._foc].nom == "Terre" and Lien.demande.is_empty())
	check("maillages lointains prêts", await attendre(func(): return p.nb_cuits() == 12, 600))
	check("titre « Système solaire »", p._info.text.begins_with("Système solaire · Terre"), p._info.text.get_slice("\n", 0))
	check("date du jour, temps réel", absf(p._temps - Time.get_unix_time_from_system()) < 2.0 and p._info.text.contains(p.date_texte(p._temps)) and p._info.text.contains("temps réel"), p.date_texte(p._temps))
	check("la Terre s'ouvre du côté du jour", p._dir.dot(p._v3(p._rel[0]).normalized()) > 0.6)
	check("rendu de l'espace : nuages visibles, photo posée", p._nuages.visible and p._mat.get_shader_parameter("terre") > 0.99)
	var dn0: float = p._nuages.material_override.get_shader_parameter("derive")
	await create_timer(0.6).timeout
	var dn1: float = p._nuages.material_override.get_shader_parameter("derive")
	check("nuages en mouvement en temps réel", absf(dn1 - dn0) > 0.001, "%.4f tour" % absf(dn1 - dn0))
	check("lumières du monde réel coupées au départ", not p.lumieres_reelles and p._mat.get_shader_parameter("monde") == 0.0)
	p.basculer_lumieres()
	await process_frame
	await process_frame
	check("option : lumières du monde réel", p._mat.get_shader_parameter("monde") == 1.0)
	p.basculer_lumieres()
	check("lumières selon la population", p.force_lumiere(0) < p.force_lumiere(5000) and p.force_lumiere(5000) < p.force_lumiere(200000) and p.force_lumiere(9000000) == 1.0)
	# En altitude, 3 heures font défiler 45° de sol sous la caméra ; près du sol, la caméra suit.
	var lon0 := atan2(p._dir.x, p._dir.z)
	p._avance += 10800.0
	await process_frame
	await process_frame
	var dl := rad_to_deg(wrapf(atan2(p._dir.x, p._dir.z) - lon0, -PI, PI))
	check("la Terre tourne de 45° vers l'est en 3 heures", absf(dl + 45.1) < 0.5, "%.2f°" % dl)
	p._recul = 5000.0
	p._recul_but = 5000.0
	var d1: Vector3 = p._dir
	var so: Vector3 = p._v3(p._rel[0]).normalized()
	p._avance += 10800.0
	await process_frame
	await process_frame
	check("près du sol : couleurs du jeu, sans nuages", not p._nuages.visible and p._mat.get_shader_parameter("terre") == 0.0)
	check("près du sol : même endroit, le Soleil se déplace", p._dir.is_equal_approx(d1) and rad_to_deg(so.angle_to(p._v3(p._rel[0]).normalized())) > 35.0)
	for k in 3:
		p._changer_vitesse()
	check("10 jours par seconde, ralenti près de la Terre", p.vitesse_t == 864000.0 and p._vitesse() < 7200.0 and p._frein)
	p._changer_vitesse()
	check("retour au temps réel", p.vitesse_t == 1.0)
	p.maintenant()
	await process_frame
	await process_frame
	check("« Revenir à maintenant »", absf(p._temps - Time.get_unix_time_from_system()) < 2.0)
	var t0 := Time.get_ticks_usec()
	for k in 200:
		p._positions()
	print("INFO positions de tous les corps : %.2f ms par image" % ((Time.get_ticks_usec() - t0) / 200000.0))
	var i_m: int = p.sys.indice_de(Gen.SOL + 4, 7)
	p.aller_vers(i_m)
	await attendre(func(): return not p.en_transition(), 400)
	check("Mars au premier plan", p.gen.graine == Gen.SOL + 4 and p.sys.corps[p._foc].nom == "Mars")
	# Carré constructible, sans effacer de ville : le premier libre.
	var c := Vector3i(-1, -1, -1)
	for k in 400:
		var a: Vector3i = p.gen.carre_de(Vector3(cos(k * 0.7), 0.5 * sin(k * 0.31), sin(k * 0.7)).normalized())
		if Registre.ville(p.fiche, a.x, a.y, a.z).is_empty() and p.gen.resume_carre(a.x, a.y, a.z).terre > 45.0:
			c = a
			break
	check("carré constructible sur Mars", c.x >= 0, str(c))
	p.choisir(c)
	p._choisir_taille(64)
	p.fonder()
	check("ville sur Mars : partie ouverte", await attendre(func():
		var j = current_scene
		return j != null and j.name == "GameScene" and j._booted and j._map_type == j.MAP_PLANETE and not j._loading._active and j._road.count(0) < j._road.size()))
	var g = current_scene
	check("terrain de Mars, sans eau", g._pgen.graine == Gen.SOL + 4 and g._planete.get("systeme") == [Gen.SOL, 8], str(g._planete))
	await attendre(func(): return Registre.ville(Registre.lire(Gen.SOL + 4, 7), c.x, c.y, c.z).size() > 0, 600)
	g.retour_planete()
	await attendre(func(): return current_scene != null and current_scene.name == "Planete" and current_scene.gen != null)
	p = current_scene
	check("retour sur Mars, dans le système solaire", p.sys.solaire and p.gen.graine == Gen.SOL + 4 and p._choix == c)
	# La ville du test est retirée (elle seule).
	DirAccess.remove_absolute(Registre.chemin_ville(Gen.SOL + 4, 7, c.x, c.y, c.z))
	var fi := Registre.lire(Gen.SOL + 4, 7)
	fi.villes.erase(Registre.cle(c.x, c.y, c.z))
	Registre.ecrire(fi)
	p.ouvrir(Gen.SOL + 9, 6)
	check("réouverture directe de Titan : système solaire", p.sys.solaire and p.sys.corps[p._foc].nom == "Titan")
	p.ouvrir(4242, 6)
	check("retour à un système tiré au hasard", not p.sys.solaire and p.gen.graine == 4242 and not p.gen.terre)
	print("TEST SOLAIRE : %d réussis, %d échecs" % [ok, ko])
	quit(0 if ko == 0 else 1)
