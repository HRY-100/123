extends "res://outils/tests/test_ville4.gd"
## Le terrain des bâtiments est rectangulaire et plein, à tous les âges : le sol de chaque modèle jusqu'aux coins, les murs
## contre les voisins et la route, le chantier, le cadre de choix, le repère d'ordre, l'herbe effacée, le bord de l'eau ; posés à la main, ils touchent la route et
## leurs voisins. En trois parties, à lancer en même temps :
## godot --headless --path . -s res://outils/tests/test_terrains.gd -- modeles|jeu|colle
## Sans nom : toutes. Écrit dans user://essai_terrains_*.json.

const SANS_SOL := ["PIEGE", "PRAIRIE", "PALISSADE", "PORTE", "PORTE_CLOSE", "REMPART"]   # rien au sol, ou une longueur de mur
const OUVERTS := ["GRANDE_TENTE", "MAISON_COMMUNAUTAIRE", "CENTRE_ADMINISTRATIF", "BATIMENT_ADMINISTRATIF", "PARCELLES", "POINT_EAU"]   # une place, un champ


func _tout() -> void:
	var a := OS.get_cmdline_user_args()
	var parties: Array = Array(a) if not a.is_empty() else ["modeles", "jeu", "colle"]
	Fichier.chemin = "user://essai_terrains_%s.json" % parties[0]
	Preferences.chemin = "user://essai_terrains_%s.cfg" % parties[0]
	OS.add_logger(journal)
	for p in parties:
		print("--- ", p)
		await call("_" + p)
	check("aucune erreur de script", journal.erreurs.is_empty(), str(journal.erreurs).left(300))
	OS.remove_logger(journal)
	print("RÉSULTAT : %d réussis, %d échoués" % [ok, ko])
	quit(1 if ko > 0 else 0)


func _maille(n: Node) -> Mesh:
	if n is MeshInstance3D:
		return n.mesh
	for e in n.get_children():
		var m := _maille(e)
		if m:
			return m
	return null


## Pourtour du sol d'un modèle : les points posés à terre de la matière du sol.
func _pourtour(m: Mesh) -> PackedVector2Array:
	var out := PackedVector2Array()
	for s in m.get_surface_count():
		var nom: String = m.surface_get_material(s).resource_name
		if nom.ends_with("terre_battue") or nom.ends_with("_sol") or nom == "sol":
			for q in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				if q.y < 0.002:
					out.append(Vector2(q.x, q.z))
	return out


## Modèles de bâtiments des quatre âges, avec les demi-côtés du terrain qu'ils occupent.
func _formes() -> Dictionary:
	var out := {}
	for regles in [load("res://bench/ages/age1.gd"), load("res://bench/ages/age2.gd"), load("res://bench/ages/age3.gd"), load("res://bench/ages/age4.gd")]:
		for t in [regles.get_script_constant_map().get("BATS", {}), regles.get_script_constant_map().get("BATIMENTS", {}), regles.get_script_constant_map().get("FORMES", {}),
				regles.get_script_constant_map().get("REFAITS", {}), regles.get_script_constant_map().get("ETAGES", {}), regles.get_script_constant_map().get("LOGIS", {})]:
			for type in t:
				if t[type] is Dictionary and t[type].has("modele"):
					var b: Dictionary = Age2.BATIMENTS[type]
					out[t[type].modele] = Vector2(b.get("front", b.demi), b.demi)
	return out


## Étendue de ce qui s'élève au-dessus du sol : murs, clôtures, toits ; en x, puis en z, la rue du côté des z positifs.
func _murs(m: Mesh) -> AABB:
	var out := AABB()
	var vide := true
	for s in m.get_surface_count():
		for q in m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
			if q.y > 0.5:
				out = AABB(q, Vector3.ZERO) if vide else out.expand(q)
				vide = false
	return out


func _modeles() -> void:
	var l := _formes()
	check("les quatre âges ont leurs modèles", l.size() >= 40 and range(1, 5).all(func(k): return l.keys().any(func(n): return Dessin._chemin(n).contains("AGE%02d" % k))), str(l.size()))
	var trous := []
	var larges := []
	var ecarts := []
	var loin := []
	var vus := 0
	for nom in l:
		if SANS_SOL.any(func(x): return nom.ends_with(x)):
			continue
		var t: Vector2 = l[nom]
		for suite in ["", "_B", "_OS", "_B_OS"]:
			var f: String = Dessin._chemin(nom + suite)
			if not ResourceLoader.exists(f):
				continue
			vus += 1
			var racine: Node = load(f).instantiate()
			var p := _pourtour(_maille(racine))
			var murs := _murs(_maille(racine))
			var tout := _maille(racine).get_aabb()
			racine.free()
			for coin in [t, -t, Vector2(-t.x, t.y), Vector2(t.x, -t.y)]:          # le sol, jusque dans les coins
				var d: float = INF if p.is_empty() else Array(p).map(func(q): return q.distance_to(coin)).min()
				if d > 0.05:
					trous.append("%s %.2f" % [nom + suite, d])
					break
			if tout.position.x < -t.x - 0.01 or tout.end.x > t.x + 0.01 or tout.position.z < -t.y - 0.01:
				larges.append("%s %s %s sur %s" % [nom + suite, tout.position, tout.end, t])
			if suite.ends_with("OS") or OUVERTS.any(func(x): return nom.ends_with(x)):
				continue
			if murs.position.x > -t.x + 0.12 or murs.end.x < t.x - 0.12:
				ecarts.append("%s %.2f %.2f sur %.1f" % [nom + suite, murs.position.x, murs.end.x, t.x])
			if murs.end.z < t.y - 0.3:
				loin.append("%s %.2f sur %.1f" % [nom + suite, murs.end.z, t.y])
	check("tous ont été regardés", vus >= 90, str(vus))
	check("le sol de chaque bâtiment va jusqu'aux quatre coins de son terrain", trous.is_empty(), str(trous).left(400))
	check("aucun ne déborde chez ses voisins ni derrière lui", larges.is_empty(), str(larges).left(400))
	check("ses murs ou sa clôture touchent les voisins, à gauche et à droite", ecarts.is_empty(), str(ecarts).left(700))
	check("il touche la route", loin.is_empty(), str(loin).left(700))
	var ch: Node = load("res://modeles/age_01/AGE01_CHANTIER.gltf").instantiate()
	var pc := _pourtour(_maille(ch))
	ch.free()
	check("le chantier aussi remplit son terrain", Array(pc).any(func(q): return minf(absf(q.x), absf(q.y)) > 4.95), str(pc.size()))


func _coins(m: Mesh) -> float:
	return Array(m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]).map(func(q): return minf(absf(q.x), absf(q.z))).max()


func _jeu() -> void:
	await _nouveau()
	await _passe()
	await _cite()
	apprendre(["3A1", "3A4", "3D4", "4A3", "4A4"])
	await _ville()
	_tenir()
	var d = c.dessin
	var u := poser("universite", c.monde.site, 26.0)
	c.commandes.objet = {"genre": "batiment", "n": u.n}
	d._montrer_choix()
	check("un bâtiment choisi a un cadre carré", d._cible.visible and _coins(d._cible.mesh) > 0.99, "%.2f" % _coins(d._cible.mesh))
	check("juste à la taille de son terrain", is_equal_approx(d._cible.scale.x, v.infos(u).demi) and Vector2(d._cible.position.x, d._cible.position.z).distance_to(u.pos) < 0.01, str(d._cible.scale))
	c.commandes.objet = {"genre": "tente", "n": 0}
	d._montrer_choix()
	check("le centre de la ville aussi", _coins(d._cible.mesh) > 0.99 and is_equal_approx(d._cible.scale.x, v.infos(v.batiments[0]).demi) and Vector2(d._cible.position.x, d._cible.position.z).distance_to(v.batiments[0].pos) < 0.01, str(d._cible.scale))
	var arbre: Dictionary = c.monde.gisements.values().filter(func(x): return x.genre == "arbre")[0]
	c.commandes.objet = {"genre": "arbre", "n": arbre.n}
	d._montrer_choix()
	check("un arbre garde son anneau", d._cible.visible and _coins(d._cible.mesh) < 0.8, "%.2f" % _coins(d._cible.mesh))
	c.commandes.objet = {}
	apprendre(["4C1"])
	c.commandes.choix = g.slice(0, 1)
	c.commandes.agir({"genre": "batiment", "n": u.n})
	check("l'ordre donné à un bâtiment se montre par un cadre", _coins(d._repere.mesh) > 0.99, "%.2f" % _coins(d._repere.mesh))
	d.reperer(u.pos + Vector2(30, 0))
	check("un simple déplacement, par un anneau", _coins(d._repere.mesh) < 0.8, "%.2f" % _coins(d._repere.mesh))
	var tours := {}
	for y in range(-120, 121, 8):
		for x in range(-120, 121, 8):
			tours[snappedf(v.orienter("camp_peche", c.monde.site + Vector2(x, y)) / (PI * 0.5), 0.01)] = true
	check("au bord de l'eau, on se tourne d'un quart de tour à l'autre", tours.size() > 1 and tours.keys().all(func(t): return is_equal_approx(t, roundf(t))), str(tours.keys()))
	var na := naval()
	na.tour = 0.4
	await rouvrir()
	check("un bâtiment posé en biais avant se redresse", is_zero_approx(v.batiments[na.n].tour), str(v.batiments[na.n].tour))
	d = c.dessin
	u = v.batiments[u.n]
	d.tondre(u.pos, Vector2.ONE * v.infos(u).demi)
	await process_frame
	await process_frame
	var reste := 0
	var coin := 0
	for ici in d._carres:
		for k in 2:
			var h = d._carres[ici][k] if d._carres[ici].size() > k else null
			if h == null:
				continue
			var t: PackedFloat32Array = h.buffer
			for i in range(0, t.size(), 16):
				var q: Vector2 = Vector2(ici) * d.PRE + Vector2(t[i + 3], t[i + 11]) - u.pos
				if maxf(absf(q.x), absf(q.y)) < v.infos(u).demi * 0.94:
					coin += int(q.length() > v.infos(u).demi)
					reste += int(absf(t[i + 5]) > 0.0)
	check("l'herbe s'efface jusque dans les coins", d._carres.is_empty() or (coin > 0 and reste == 0), "%d carrés, %d touffes de coin, %d restent" % [d._carres.size(), coin, reste])


# --- Posés à la main : contre la route et contre les voisins ----------------------------------------------------------------

## Le milieu d'une bande de terre libre et plate de 60 m sur 28, pour une route de 32 m et des maisons autour.
func bande() -> Vector2:
	var places := [Vector2(-12, -6), Vector2(-2, -6), Vector2(8, -6), Vector2(-10, 6), Vector2(4, 6), Vector2(-22, 0), Vector2(22, 0)]
	for pas in range(20, 110, 4):
		for k in 24:
			var q: Vector2 = v.caler(c.monde.site + Vector2.from_angle(TAU * k / 24.0) * pas)
			if places.all(func(d): return v.refus("maison", q + d) == "") and range(-8, 9).all(func(x): return c.monde.libre(c.monde.maille(q + Vector2(x * 2.0, 0.0)))):
				return q
	return Vector2.INF


func ecart(a: Dictionary, b: Dictionary) -> Vector2:
	return (Vector2(a.pos) - Vector2(b.pos)).abs() - v.cotes(a) - v.cotes(b)


func _colle() -> void:
	await _nouveau()
	await _passe()
	c.gens.stock.merge({"nourriture": 9000, "bois": 9000, "pierre": 9000}, true)
	var q := bande()
	check("une bande de terre libre", q != Vector2.INF)
	var avant: Dictionary = v.fonder("maison", q + Vector2(8, -6))   # posée avant la route
	check("sans route, elle regarde vers vous", avant.tour == 0.0)
	c.gens.stock.merge({"nourriture": 9000, "bois": 9000, "pierre": 9000}, true)
	var derriere: Dictionary = v.fonder("maison", q + Vector2(4, 6))
	var rue_: Array = range(-8, 9).map(func(x): return c.monde.maille(q + Vector2(x * 2.0, 0.0)))
	v.routes.poser(rue_)
	v.routes.poser(v.routes.trace(c.monde.site, q - Vector2(16, 0)))
	check("la route passe dans son dos : elle se tourne vers elle", is_equal_approx(absf(derriere.tour), PI) and is_equal_approx(avant.tour, 0.0), "%.2f %.2f" % [derriere.tour, avant.tour])
	# Au bord de la route, à une maille près.
	check("elle se pose tout contre la route", v.refus("maison", q + Vector2(-2, -6)) == "" and v.refus("maison", q + Vector2(-2, -4)) == "Une route passe ici", v.refus("maison", q + Vector2(-2, -4)))
	check("et tout contre sa voisine, sans la chevaucher", v.refus("maison", Vector2(avant.pos) + Vector2(-10, 0)) == "" and v.refus("maison", Vector2(avant.pos) + Vector2(-8, 0)) == "Trop près d'un autre bâtiment", v.refus("maison", Vector2(avant.pos) + Vector2(-8, 0)))
	var l := [avant, derriere]
	for d in [Vector2(-2, -6), Vector2(-12, -6), Vector2(-10, 6), Vector2(-22, 0), Vector2(22, 0)]:
		c.gens.stock.merge({"nourriture": 9000, "bois": 9000, "pierre": 9000}, true)
		l.append(v.fonder("maison", q + d))
	check("les sept sont posées", l.all(func(b): return not b.is_empty()))
	check("aucun espace entre trois voisines", is_zero_approx(ecart(l[0], l[2]).x) and is_zero_approx(ecart(l[2], l[3]).x), "%s %s" % [ecart(l[0], l[2]), ecart(l[2], l[3])])
	check("la façade de chacune touche la route, de quelque côté qu'elle soit", l.all(func(b): return v.routes.mailles.has(c.monde.maille(v.devant(b, 0.1)))), str(l.map(func(b): return snappedf(b.tour, 0.01))))
	check("elle occupe tout son terrain, et la route reste libre", l.all(func(b): return v.routes.terrain(b).all(func(m): return not c.monde.libre(m))) and rue_.all(c.monde.libre))
	# Le terrain d'une ferme : dix mètres sur la rue, six de profondeur.
	check("une ferme : dix mètres sur la rue, six de profondeur", v.cotes({"n": 1, "type": "fermette", "tour": 0.0}) == Vector2(5, 3) and v.cotes({"n": 1, "type": "fermette", "tour": PI * 0.5}) == Vector2(3, 5))
	# On y travaille au pied du mur, hors du terrain.
	var qui: Array = c.gens.gens.slice(0, 4)
	c.gens.employer(qui, l[2])
	for _i in 400:
		c.avancer(0.25)
		if qui.all(func(p): return p.etat == "travail"):
			break
	var loin: Array = qui.map(func(p): return snappedf(maxf(absf(p.pos.x - l[2].pos.x), absf(p.pos.y - l[2].pos.y)) - v.infos(l[2]).demi, 0.01))
	check("on y travaille au pied du mur", qui.all(func(p): return p.etat == "travail") and loin.min() > 0.0 and loin.max() < 0.8, str(loin))
