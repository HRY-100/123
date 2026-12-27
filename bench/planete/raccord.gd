extends RefCounted
## Raccord des deux vues (étape 2 du zoom sans chargement) : la ville vue de haut, réduite à
## deux petites images (hauteur, couleur du sol). La planète s'en sert pour prendre la forme et
## les couleurs de la ville avant de s'effacer.
## Repère de la ville : x et z en mètres depuis le centre de la carte, un point tous les 12 m.

const Fils := preload("res://bench/fils.gd")

const COTE := 320                  # points par côté
const PAS := 12.0                  # m
const EAU_Y := -1.0                # niveau de l'eau dans la ville
const ANGLE := 1.1868239          # 68° : inclinaison de la caméra de la ville au-delà de 720 m
const RELAIS_MIN := 1100.0        # m : hauteur la plus basse du passage entre les deux vues
const PLAT := 1800.0              # m : jusque-là, la caméra de la planète est celle de la ville
const CHAMP_VILLE := 60.0         # degrés
const CHAMP_PLANETE := 55.0

const ROUTE := Color(0.27, 0.27, 0.28)
const TOIT := Color(0.42, 0.38, 0.35)
const ARBRES := Color(0.13, 0.19, 0.08)


# Ce que l'on quitte reste en mémoire (la planète pendant la visite d'une ville, la dernière
# ville pendant le survol de la planète) : y revenir ne recharge rien.
const VIDEO_MAX := 2200 << 20     # octets de mémoire vidéo déjà pris : au-delà, rien n'est gardé [PI]
const LIBRE_MIN := 1000 << 20     # octets de mémoire vive à laisser libres [PI]
static var garder := true         # faux : tout est rendu à chaque passage, comme avant (tests)


static func place_en_memoire() -> bool:
	if not garder or RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) > VIDEO_MAX:
		return false
	var m := OS.get_memory_info()
	var libre := int(m.get("free" if OS.get_name() == "Windows" else "available", -1))
	return libre < 0 or libre > LIBRE_MIN


## Hauteur où l'on passe de la ville (carte de n cases) à la planète, et l'inverse.
static func relais(n: int) -> float:
	return maxf(RELAIS_MIN, 900.0 * n / 64.0)


# La caméra ne dépend que de sa hauteur, la même règle des deux côtés du passage : rien ne
# bouge tant que le joueur ne zoome pas.

## Inclinaison (rad) : celle de la ville près du sol, à la verticale en altitude.
static func inclinaison(recul: float, rayon: float) -> float:
	if recul <= PLAT:
		var t := clampf(inverse_lerp(log(6.0), log(720.0), log(recul)), 0.0, 1.0)
		return deg_to_rad(lerpf(4.0, 68.0, smoothstep(0.0, 1.0, t)))
	return lerpf(ANGLE, PI * 0.5, smoothstep(log(PLAT), log(maxf(rayon * 0.45, 6000.0)), log(recul)))


static func champ(recul: float) -> float:
	return lerpf(CHAMP_VILLE, CHAMP_PLANETE, smoothstep(log(PLAT), log(9000.0), log(recul)))


## Part de la brume selon la hauteur : au-dessus de 900 m, elle s'amincit pour que le sol reste
## visible pendant le passage.
static func brume(recul: float) -> float:
	return minf(1.0, 900.0 / recul)


## Part de l'aspect de la ville que prend la planète à cette hauteur (relais : relais()).
static func part(recul: float, haut: float) -> float:
	return 1.0 - smoothstep(log(haut * 1.3), log(maxf(6000.0, haut * 3.3)), log(recul))


## Demi-côté couvert, en mètres.
static func demi() -> float:
	return COTE * PAS * 0.5


## Vue de haut de la ville prête : {"hauteur": texture, "couleur": texture (alpha : eau),
## "relief": la première image, "sol": hauteur du sol au centre}. Le sol naturel se calcule sur
## les autres cœurs : il ne change jamais ; ce que le joueur a aménagé s'ajoute ensuite ici.
static func carte(g: Node) -> Dictionary:
	var d := {"moy": _couleurs_moyennes(g), "bois": FastNoiseLite.new(), "large": _couleur_eau(g, 1.0),
		"rives": [_couleur_eau(g, 0.1), _couleur_eau(g, 0.45)]}
	d.bois.seed = g._map_seed + 41    # même bruit que les forêts (city_terrain.gd)
	d.bois.frequency = 0.08
	var hs := PackedFloat32Array()
	var cs := PackedByteArray()
	var parts: Array = []
	if g._ht_on:
		parts = await Fils.tous(g, Fils.bandes(COTE, _rangs.bind(g, d)))
	else:   # sans Terrain3D, les sommets lus ici changent quand le joueur bâtit : fil principal
		for j in COTE:
			parts.append(_rangs(j, j + 1, g, d))
			await g._souffler()
	for b in parts:
		hs.append_array(b[0])
		cs.append_array(b[1])
	await g._souffler()
	if g._relief.actif:
		_amenager(g, d, hs, cs)
		await g._souffler()
	_batir(g, cs)
	await g._souffler()
	var ih := Image.create_from_data(COTE, COTE, false, Image.FORMAT_RF, hs.to_byte_array())
	var ic := Image.create_from_data(COTE, COTE, false, Image.FORMAT_RGBA8, cs)
	return {"hauteur": ImageTexture.create_from_image(ih), "couleur": ImageTexture.create_from_image(ic), "relief": ih,
		"sol": maxf(g._ground_h(0.0, 0.0), 0.0)}


## Rangées a à b de la vue, sol naturel (fil de calcul) : [hauteurs, couleurs].
static func _rangs(a: int, b: int, g: Node, d: Dictionary) -> Array:
	var hs := PackedFloat32Array()
	hs.resize((b - a) * COTE)
	var cs := PackedByteArray()
	cs.resize((b - a) * COTE * 4)
	var bord: float = g._rsize * g.CELL * 0.5 - 12.0
	for j in range(a, b):
		var z := (j + 0.5) * PAS - demi()
		for i in COTE:
			var x := (i + 0.5) * PAS - demi()
			var h: float
			var c: Color
			if absf(x) < bord and absf(z) < bord:
				h = g._sol_naturel(x, z)
				c = _couleur_sol(g, d, x, z, h)
			else:
				var l: Array = g._lointain(x, z)
				h = l[0]
				c = d.large if h < EAU_Y else l[1]
			_point(hs, cs, (j - a) * COTE + i, h, c)
	return [hs, cs]


static func _point(hs: PackedFloat32Array, cs: PackedByteArray, k: int, h: float, c: Color) -> void:
	hs[k] = maxf(h, EAU_Y)
	cs[k * 4] = c.r8
	cs[k * 4 + 1] = c.g8
	cs[k * 4 + 2] = c.b8
	cs[k * 4 + 3] = 255 if h < EAU_Y else 0


## Terrasses, talus et routes en pente : les cases aménagées et leurs voisines, une case un point.
static func _amenager(g: Node, d: Dictionary, hs: PackedFloat32Array, cs: PackedByteArray) -> void:
	var n: int = g.N
	var o := (COTE - n) >> 1
	var marge: int = g._relief.LARGEUR_TALUS
	var terrasse: int = g._relief.TERRASSE
	var etat: PackedByteArray = g._relief.etat
	var h0: PackedFloat32Array = g._relief.h0
	var gx: PackedFloat32Array = g._relief.gx
	var gz: PackedFloat32Array = g._relief.gz
	var route: PackedByteArray = g._road
	var vues := {}
	for i in n * n:
		if etat[i] != terrasse and (route[i] == 0 or (h0[i] == 0.0 and gx[i] == 0.0 and gz[i] == 0.0)):
			continue
		@warning_ignore("integer_division")
		var cz := i / n
		for z in range(cz - marge, cz + marge + 1):
			for x in range(i % n - marge, i % n + marge + 1):
				vues[Vector2i(x + o, z + o)] = true
	for v: Vector2i in vues:
		var x := (v.x + 0.5) * PAS - demi()
		var z := (v.y + 0.5) * PAS - demi()
		var h: float = g._ground_h(x, z)
		_point(hs, cs, v.y * COTE + v.x, h, _couleur_sol(g, d, x, z, h))


## Couleur moyenne (linéaire) de chaque texture de sol.
static func _couleurs_moyennes(g: Node) -> Array:
	var out: Array = []
	for nom in ["grass", "rock", "sand", "snow", "dirt", "sol_nu"]:
		var c = g._t3d_cache.get("m_" + nom)
		out.append((c as Color).srgb_to_linear() if c is Color else Color(0.1, 0.13, 0.05))
	return out


## Sol affiché par Terrain3D (textures × teinte), assombri par les arbres.
static func _couleur_sol(g: Node, d: Dictionary, x: float, z: float, h: float) -> Color:
	var moy: Array = d.moy
	var c := Color(0.1, 0.13, 0.05)
	var res: int = g.T3D_RES
	if g._ht_cols.size() == res * res * 4:
		var ext := float(g._rsize * g.CELL)
		var px := clampi(roundi((x + ext * 0.5) * res / ext), 0, res - 1)
		var pz := clampi(roundi((z + ext * 0.5) * res / ext), 0, res - 1)
		var k := pz * res + px
		var ct: int = g._ht_ctrl[k]
		c = (moy[(ct >> 27) & 31] as Color).lerp(moy[(ct >> 22) & 31], ((ct >> 14) & 255) / 255.0)
		var t := Color8(g._ht_cols[k * 4], g._ht_cols[k * 4 + 1], g._ht_cols[k * 4 + 2]).srgb_to_linear()
		c = Color(c.r * t.r, c.g * t.g, c.b * t.b)
	elif g._sol_nu:
		c = (g._sol_couleur as Color).srgb_to_linear()
	if h < EAU_Y:
		var cu := roundi(x / g.CELL + (g.N - 1) * 0.5) + int(g.MARGIN_CELLS)
		var cv := roundi(z / g.CELL + (g.N - 1) * 0.5) + int(g.MARGIN_CELLS)
		for r in [1, 2]:   # bande claire le long des rives
			for q in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
				if g._ht_type(cu + q.x, cv + q.y) != g.T_WATER:
					return d.rives[r - 1]
		return d.large
	if not g._sol_nu:
		var u: float = x / g.CELL + (g.N - 1) * 0.5
		var v: float = z / g.CELL + (g.N - 1) * 0.5
		var dedans: bool = u > -0.5 and v > -0.5 and u < g.N - 0.5 and v < g.N - 0.5
		var pente: bool = g._ht_type(roundi(u + g.MARGIN_CELLS), roundi(v + g.MARGIN_CELLS)) == g.T_HILL
		if h < 60.0 and (pente or not dedans):
			var dens := smoothstep(-0.25, 0.35, d.bois.get_noise_2d(roundf(u) + g.MARGIN_CELLS, roundf(v) + g.MARGIN_CELLS))
			c = c.lerp(ARBRES.srgb_to_linear(), dens * (0.7 if pente else 0.45))
	return c.linear_to_srgb()


## Couleur de l'eau de la ville, de la rive (0) au large (1).
static func _couleur_eau(g: Node, prof: float) -> Color:
	var a = g._water_mat.get_shader_parameter("shallow") if g._water_mat else null
	var b = g._water_mat.get_shader_parameter("deep") if g._water_mat else null
	return (a if a is Color else Color(0.09, 0.4, 0.4)).lerp(b if b is Color else Color(0.015, 0.08, 0.15), prof)


## Routes et bâtiments : une case, un point.
static func _batir(g: Node, cs: PackedByteArray) -> void:
	var n: int = g.N
	var o := (COTE - n) >> 1
	var poser := func(cx: int, cz: int, c: Color) -> void:
		if cx < 0 or cz < 0 or cx >= n or cz >= n:
			return
		var k := ((cz + o) * COTE + cx + o) * 4
		cs[k] = c.r8
		cs[k + 1] = c.g8
		cs[k + 2] = c.b8
		cs[k + 3] = 0
	for i in n * n:
		if g._road[i] != 0:
			@warning_ignore("integer_division")
			poser.call(i % n, i / n, ROUTE)
	for b in g._bld.values():
		for dz in int(b.d):
			for dx in int(b.w):
				poser.call(int(b.x) + dx, int(b.z) + dz, TOIT)
	if g.has_method("marques_de_haut"):   # camp : ses arbres, ses chemins et ses bâtiments ne remplissent pas leur case
		for m in g.marques_de_haut():
			if m[0] >= 0 and m[1] >= 0 and m[0] < n and m[1] < n:
				var k: int = ((m[1] + o) * COTE + m[0] + o) * 4
				poser.call(m[0], m[1], Color8(cs[k], cs[k + 1], cs[k + 2]).lerp(m[2], m[3]))
