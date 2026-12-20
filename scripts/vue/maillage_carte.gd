class_name MaillageCarte
extends RefCounted
## Construit le maillage 3D d'une carte (vue de près) : un point par point de grille,
## couleur selon le terrain, l'eau ramenée au niveau 0. Le maillage est en coordonnées
## locales : (0, 0) = coin nord-ouest de la carte, 1 cellule = Planete.TAILLE_CASE mètres.

static func construire(carte: Carte, pas := 1) -> ArrayMesh:
	var N := Planete.CELLULES
	var T := Planete.TAILLE_CASE
	var n := N / pas + 1
	var sommets := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	sommets.resize(n * n)
	normales.resize(n * n)
	couleurs.resize(n * n)
	for yy in n:
		for xx in n:
			var x := xx * pas
			var y := yy * pas
			var h := Carte.metres(carte.hauteur_point(x, y))
			sommets[yy * n + xx] = Vector3(x * T, h, y * T)
			var hg := _h(carte, x - pas, y)
			var hd := _h(carte, x + pas, y)
			var hh := _h(carte, x, y - pas)
			var hb := _h(carte, x, y + pas)
			normales[yy * n + xx] = Vector3(hg - hd, 2.0 * pas * T, hh - hb).normalized()
			var t := carte.terrain(mini(x, N - 1), mini(y, N - 1))
			var col: Color = Planete.COULEURS_TERRAIN[t]
			if t == Planete.Terrain.EAU:
				col = col.darkened(clampf(-carte.hauteur_point(x, y) * 0.8, 0.0, 0.5))
			couleurs[yy * n + xx] = col
	var indices := PackedInt32Array()
	indices.resize((n - 1) * (n - 1) * 6)
	var k := 0
	for yy in n - 1:
		for xx in n - 1:
			var a := yy * n + xx
			indices[k] = a
			indices[k + 1] = a + 1
			indices[k + 2] = a + n
			indices[k + 3] = a + 1
			indices[k + 4] = a + n + 1
			indices[k + 5] = a + n
			k += 6
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = sommets
	arrays[Mesh.ARRAY_NORMAL] = normales
	arrays[Mesh.ARRAY_COLOR] = couleurs
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


## Hauteur en mètres d'un point de grille, y compris juste au-delà du bord (lue sur la
## planète) : les normales des deux côtés d'un bord sont ainsi identiques, sans couture.
static func _h(carte: Carte, x: int, y: int) -> float:
	var N := Planete.CELLULES
	if x >= 0 and x <= N and y >= 0 and y <= N:
		return Carte.metres(carte.hauteur_point(x, y))
	var o := carte.origine_globale()
	return Carte.metres(carte.planete.hauteur(o.x + x, clampi(o.y + y, 0, Planete.hauteur_globale_max())))


## Ruban de route posé sur le terrain, en coordonnées du monde « déplié » (mètres).
static func ruban_route(planete: Planete, chemin: Array[Vector2i], largeur := 5.0) -> ArrayMesh:
	var W := Planete.largeur_globale()
	var T := Planete.TAILLE_CASE
	var pts := PackedVector3Array()
	var gx_prec := chemin[0].x
	var decal := 0
	for g in chemin:
		var dx := g.x - gx_prec
		if dx > W / 2:
			decal -= W
		elif dx < -W / 2:
			decal += W
		gx_prec = g.x
		var ux := g.x + decal
		var h := Carte.metres(planete.hauteur(g.x + 0.5, g.y + 0.5))
		pts.append(Vector3((ux + 0.5) * T, h + 1.2, (g.y + 0.5) * T))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pts.size() - 1:
		var d := (pts[k + 1] - pts[k])
		d.y = 0.0
		var cote := Vector3(-d.z, 0, d.x).normalized() * largeur * 0.5
		var a := pts[k] - cote
		var b := pts[k] + cote
		var c := pts[k + 1] - cote
		var e := pts[k + 1] + cote
		for p in [a, c, b, b, c, e]:
			st.set_normal(Vector3.UP)
			st.add_vertex(p)
	return st.commit()
