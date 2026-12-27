extends SceneTree
## Les corps et leurs gestes : mouvements de la Universal Animation Library transposés (modeles/gens/gestes.res) et
## gestes calculés. On mesure la place des mains, des pieds et de la tête, sans écran.
## godot --headless --path . -s res://outils/tests/test_gestes.gd

const Corps := preload("res://bench/ages/corps.gd")
const Journal := preload("res://outils/tests/test_age4.gd").Journal
const IMAGE := 1.0 / 60.0
var ok := 0
var ko := 0
var journal := Journal.new()


func _initialize() -> void:
	OS.add_logger(journal)
	_tout.call_deferred()


func check(nom: String, cond: bool, detail := "") -> void:
	if cond:
		ok += 1
	else:
		ko += 1
	print("TEST %s %s %s" % ["OK    " if cond else "ÉCHEC ", nom, detail])


func figure(femme := false, k := 0, outil := "", charge := "", arme := "") -> Node3D:
	var f := Corps.Figure.new(femme, k, 4)
	root.add_child(f)
	f.tenir(outil)
	f.porter(charge)
	f.equiper(arme)
	return f


## Où est cet os, à l'échelle de la personne.
func ou(f, os: int) -> Vector3:
	return (f.sk.transform * f.sk.get_bone_global_pose(os)).origin


func jouer(f, geste: String, secondes: float, vitesse := 0.0, t := -1.0) -> void:
	for i in roundi(secondes / IMAGE):
		f.poser(geste, i * IMAGE if t < 0.0 else t, vitesse, IMAGE)


func _tout() -> void:
	await process_frame
	_marche()
	_metiers()
	_combat()
	await _suite()
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs.slice(0, 3)))
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	OS.remove_logger(journal)
	quit(1 if ko > 0 else 0)


func _marche() -> void:
	for v in [1.0, 1.4, 3.0]:
		var f = figure()
		jouer(f, "marche", 1.0, v)
		# Au sol, un pied doit rester où il est : dans le repère du corps, il recule à la vitesse de la marche.
		var recul := 0.0
		var pose := 0
		var bas := INF
		var haut := -INF
		var leve := -INF
		for i in 240:
			var avant := [ou(f, Corps.PIED_G), ou(f, Corps.PIED_D)]
			f.poser("marche", 0.0, v, IMAGE)
			var apres := [ou(f, Corps.PIED_G), ou(f, Corps.PIED_D)]
			var p := 0 if apres[0].y < apres[1].y else 1
			bas = minf(bas, apres[p].y)
			haut = maxf(haut, apres[p].y)
			leve = maxf(leve, apres[1 - p].y)
			if apres[p].y < 0.12 and avant[p].y < 0.12:
				recul += (avant[p].z - apres[p].z) / IMAGE
				pose += 1
		check("à %.1f m/s, le pied posé ne glisse pas" % v, pose > 60 and absf(recul / pose - v) < 0.2 * v, "%.2f m/s au sol, %d images" % [recul / maxi(1, pose), pose])
		check("à %.1f m/s, les pieds touchent le sol sans s'y enfoncer, l'autre se lève" % v, bas > 0.03 and bas < 0.12 and leve > 0.16, "%.2f à %.2f, levé %.2f" % [bas, haut, leve])
		f.queue_free()
	var f = figure()
	jouer(f, "marche", 0.5, 1.4)
	var lent: String = f._geste
	jouer(f, "marche", 0.5, 3.0)
	var vite: String = f._geste
	jouer(f, "marche", 0.5, 2.2)
	var entre: String = f._geste
	jouer(f, "marche", 0.5, 1.4)
	check("elle marche, court quand elle va vite, et n'hésite pas entre les deux", [lent, vite, entre, f._geste] == ["marche", "course", "course", "marche"], str([lent, vite, entre, f._geste]))
	# Les bras vont à l'inverse des jambes.
	var ensemble := 0.0
	for i in 160:
		f.poser("marche", 0.0, 1.4, IMAGE)
		ensemble += (ou(f, Corps.MAIN_G).z - ou(f, Corps.MAIN_D).z) * (ou(f, Corps.PIED_G).z - ou(f, Corps.PIED_D).z)
	check("le bras gauche avance avec la jambe droite", ensemble < 0.0, "%.2f" % ensemble)
	f.queue_free()
	for charge in ["bois", "grain", "pierre"]:
		f = figure(false, 1, "", charge)
		var loin := 0.0
		for i in 90:
			f.poser("marche", 0.0, 3.0, IMAGE)
			if i > 20:
				for main in [Corps.MAIN_G, Corps.MAIN_D]:
					loin = maxf(loin, ou(f, main).distance_to(f.global_transform.affine_inverse() * f._charge.global_position))
		check("les mains restent sur la charge en courant (%s)" % charge, loin < 0.4, "%.2f m au plus" % loin)
		f.queue_free()


func _metiers() -> void:
	for femme in [false, true]:
		var f = figure(femme, 2)
		jouer(f, "", 1.0)
		check("debout : la tête haute, les pieds à plat, %s" % ("une femme" if femme else "un homme"), ou(f, Corps.TETE).y > 1.35 and ou(f, Corps.PIED_G).y < 0.11 and ou(f, Corps.PIED_D).y < 0.11,
			"%.2f, %.2f, %.2f" % [ou(f, Corps.TETE).y, ou(f, Corps.PIED_G).y, ou(f, Corps.PIED_D).y])
		jouer(f, "cueillir", 1.0)
		var haut := 0.0
		var bouge := 0.0
		var avant := ou(f, Corps.MAIN_D)
		for i in 180:
			f.poser("cueillir", i * IMAGE, 0.0, IMAGE)
			haut = maxf(haut, ou(f, Corps.TETE).y)
			bouge += avant.distance_to(ou(f, Corps.MAIN_D))
			avant = ou(f, Corps.MAIN_D)
		check("à genoux, elle y reste et ses mains travaillent, %s" % ("une femme" if femme else "un homme"), haut < 0.95 and bouge > 0.5, "tête à %.2f, main %.2f m" % [haut, bouge])
		f.queue_free()
	for g in [["hache", "hache"], ["pic", "pic"], ["lance", "lance"], ["arc", "arc"], ["pecher", "lance"]]:
		var f = figure(false, 0, g[1])
		jouer(f, g[0], 1.0)
		var pire := 0.0
		var ecart := 0.0
		for i in 120:
			f.poser(g[0], i * IMAGE, 0.0, IMAGE)
			for p in [Corps.PIED_G, Corps.PIED_D]:
				pire = maxf(pire, absf(ou(f, p).y - 0.07 * f.sk.scale.y))
				ecart = maxf(ecart, rad_to_deg(f.sk.get_bone_global_pose(p).basis.get_rotation_quaternion().angle_to(Quaternion.IDENTITY)))
		check("au geste « %s », les pieds restent à plat au sol" % g[0], pire < 0.03 and ecart < 3.0, "%.3f m, %.1f°" % [pire, ecart])
		f.queue_free()
	var f = figure(false, 0, "hache")
	jouer(f, "hache", 1.0)
	var loin := 0.0
	for i in 120:
		f.poser("hache", i * IMAGE, 0.0, IMAGE)
		loin = maxf(loin, ou(f, Corps.MAIN_G).distance_to(ou(f, Corps.MAIN_D)))
	check("la hache se tient à deux mains", loin < 0.32, "%.2f m entre les mains" % loin)
	f.queue_free()


func _combat() -> void:
	var f = figure(false, 0, "epee", "", "leger")
	jouer(f, "frappe", 0.5, 0.0, 0.5 - f._phase)
	# La main est au plus vite quand le coup porte : à la fin du temps entre deux coups.
	var mieux := 0.0
	var quand := 0.0
	var avant := ou(f, Corps.MAIN_D)
	for i in range(1, 181):
		f.poser("frappe", 0.5 + i / 180.0 - f._phase, 0.0, IMAGE)
		var ici := ou(f, Corps.MAIN_D)
		if ici.distance_to(avant) > mieux:
			mieux = ici.distance_to(avant)
			quand = fposmod(0.5 + i / 180.0, 1.0)
		avant = ici
	check("le coup d'épée porte quand la règle le compte", absf(quand - roundf(quand)) < 0.08, "à %.2f du temps entre deux coups" % quand)
	f.queue_free()
	f = figure(false, 0, "epee", "", "leger")
	jouer(f, "", 1.0)
	var debout := ou(f, Corps.TETE).y
	var pire := 0.0
	var tete := ou(f, Corps.TETE)
	var fini := false
	for i in roundi(8.5 / IMAGE):
		fini = f.tomber(IMAGE)
		if i < 180:
			pire = maxf(pire, tete.distance_to(ou(f, Corps.TETE)))
			tete = ou(f, Corps.TETE)
	check("qui meurt tombe et reste à terre", debout > 1.3 and ou(f, Corps.TETE).y < 0.4 and not fini, "%.2f → %.2f m" % [debout, ou(f, Corps.TETE).y])
	check("il tombe sans saut", pire < 0.2, "%.2f m en une image" % pire)
	for i in roundi(3.6 / IMAGE):
		fini = f.tomber(IMAGE)
	check("puis on ne le voit plus", fini)
	f.queue_free()


## D'un geste à l'autre, aucun os ne saute.
func _suite() -> void:
	var f = figure(true, 5)
	jouer(f, "", 1.0)
	var pire := 0.0
	var ou_ := ""
	var avant := []
	for o in Corps.SQUELETTE.size():
		avant.append(ou(f, o))
	for g in [["marche", 3.0], ["cueillir", 0.0], ["marche", 1.2], ["pic", 0.0], ["parler", 0.0], ["frappe", 0.0], ["", 0.0], ["marche", 3.0], ["arc", 0.0]]:
		for i in 6:
			f.poser(g[0], i * IMAGE, g[1], IMAGE)
			for o in avant.size():
				var d: float = avant[o].distance_to(ou(f, o))
				if d > pire:
					pire = d
					ou_ = "%s, os %d" % [g[0], o]
				avant[o] = ou(f, o)
	check("on passe d'un geste à l'autre sans saut, même pris au vol", pire < 0.3, "%.2f m en une image (%s)" % [pire, ou_])
	f.queue_free()
	f = figure(false, 0, "lance")
	jouer(f, "marche", 0.5, 1.4)
	await process_frame
	await process_frame
	var main := ou(f, Corps.MAIN_D)
	check("l'outil est dans la main", (f.global_transform.affine_inverse() * f._outil.global_position).distance_to(main) < 0.08, "%.3f m" % (f.global_transform.affine_inverse() * f._outil.global_position).distance_to(main))
	f.tenir("arc")
	f.poser("", 0.0, 0.0, IMAGE)
	await process_frame
	await process_frame
	check("l'arc se tient à gauche", (f.global_transform.affine_inverse() * f._outil.global_position).distance_to(ou(f, Corps.MAIN_G)) < 0.08)
	f.queue_free()
