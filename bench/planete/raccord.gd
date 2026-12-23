extends RefCounted
## Raccord des deux vues (étape 2 du zoom sans chargement) : la ville vue de haut, réduite à
## deux petites images (hauteur, couleur du sol). La planète s'en sert pour prendre la forme et
## les couleurs de la ville avant de s'effacer.
## Repère de la ville : x et z en mètres depuis le centre de la carte, un point tous les 12 m.

const COTE := 320                  # points par côté
const PAS := 12.0                  # m
const EAU_Y := -1.0                # niveau de l'eau dans la ville
const ANGLE := 1.1868239          # 68° : inclinaison de la caméra de la ville au-delà de 720 m

const ROUTE := Color(0.27, 0.27, 0.28)
const TOIT := Color(0.42, 0.38, 0.35)
const ARBRES := Color(0.13, 0.19, 0.08)


## Demi-côté couvert, en mètres.
static func demi() -> float:
	return COTE * PAS * 0.5


## Vue de haut de la ville prête : {"hauteur": texture, "couleur": texture (alpha : eau),
## "sol": hauteur du sol au centre}. Travaille par tranches pendant la préparation en fond.
static func carte(g: Node) -> Dictionary:
	var hs := PackedFloat32Array()
	hs.resize(COTE * COTE)
	var cs := PackedByteArray()
	cs.resize(COTE * COTE * 4)
	var bord: float = g._rsize * g.CELL * 0.5 - 12.0
	var moy: Array = _couleurs_moyennes(g)
	var bois := FastNoiseLite.new()    # même bruit que les forêts (city_terrain.gd)
	bois.seed = g._map_seed + 41
	bois.frequency = 0.08
	for j in COTE:
		await g._souffler()
		var z := (j + 0.5) * PAS - demi()
		for i in COTE:
			var x := (i + 0.5) * PAS - demi()
			var k := j * COTE + i
			var h: float
			var c: Color
			var eau := false
			if absf(x) < bord and absf(z) < bord:
				h = g._ground_h(x, z)
				eau = h < EAU_Y
				c = _couleur_sol(g, moy, bois, x, z, h)
			else:
				var l: Array = g._lointain(x, z)
				h = l[0]
				eau = h < EAU_Y
				c = _couleur_eau(g, 1.0) if eau else l[1]
			hs[k] = maxf(h, EAU_Y)
			cs[k * 4] = c.r8
			cs[k * 4 + 1] = c.g8
			cs[k * 4 + 2] = c.b8
			cs[k * 4 + 3] = 255 if eau else 0
	await g._souffler()
	_batir(g, cs)
	await g._souffler()
	var ih := Image.create_from_data(COTE, COTE, false, Image.FORMAT_RF, hs.to_byte_array())
	var ic := Image.create_from_data(COTE, COTE, false, Image.FORMAT_RGBA8, cs)
	return {"hauteur": ImageTexture.create_from_image(ih), "couleur": ImageTexture.create_from_image(ic),
		"sol": maxf(g._ground_h(0.0, 0.0), 0.0)}


## Couleur moyenne (linéaire) de chaque texture de sol.
static func _couleurs_moyennes(g: Node) -> Array:
	var out: Array = []
	for nom in ["grass", "rock", "sand", "snow", "dirt", "sol_nu"]:
		var c = g._t3d_cache.get("m_" + nom)
		out.append((c as Color).srgb_to_linear() if c is Color else Color(0.1, 0.13, 0.05))
	return out


## Sol affiché par Terrain3D (textures × teinte), assombri par les arbres.
static func _couleur_sol(g: Node, moy: Array, bois: FastNoiseLite, x: float, z: float, h: float) -> Color:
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
					return _couleur_eau(g, 0.1 if r == 1 else 0.45)
		return _couleur_eau(g, 1.0)
	if not g._sol_nu:
		var u: float = x / g.CELL + (g.N - 1) * 0.5
		var v: float = z / g.CELL + (g.N - 1) * 0.5
		var dedans: bool = u > -0.5 and v > -0.5 and u < g.N - 0.5 and v < g.N - 0.5
		var pente: bool = g._ht_type(roundi(u + g.MARGIN_CELLS), roundi(v + g.MARGIN_CELLS)) == g.T_HILL
		if h < 60.0 and (pente or not dedans):
			var dens := smoothstep(-0.25, 0.35, bois.get_noise_2d(roundf(u) + g.MARGIN_CELLS, roundf(v) + g.MARGIN_CELLS))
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
