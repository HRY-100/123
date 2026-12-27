extends RefCounted
## Passage de la scène de la planète à la partie CITÉ (étape 4) : la planète remplit
## « demande » puis change de scène ; le jeu la lit une fois démarré et la vide.
## demande = {graine, niveau, face, x, y, taille, nom}

const Gen := preload("res://bench/planete/planete_gen.gd")

static var demande := {}


## Adresse d'un carré relue d'une demande ou d'un fichier : complète et dans les bornes, sinon {}.
static func adresse(v) -> Dictionary:
	if typeof(v) != TYPE_DICTIONARY:
		return {}
	for k in ["graine", "niveau", "face", "x", "y"]:
		if not (v as Dictionary).has(k):
			return {}
	var niv := int(v.niveau)
	if niv < Gen.NIVEAU_MIN or niv > Gen.NIVEAU_MAX:
		return {}
	var n := 1 << niv
	if int(v.face) < 0 or int(v.face) > 5 or int(v.x) < 0 or int(v.x) >= n or int(v.y) < 0 or int(v.y) >= n:
		return {}
	var out := {"graine": int(v.graine), "niveau": niv, "face": int(v.face), "x": int(v.x), "y": int(v.y)}
	# Version du sol du système solaire ; absente (villes d'avant) : ancien sol, le terrain ne bouge pas.
	if Gen.SOLAIRES.has(out.graine):
		out["sol"] = clampi(int(v.get("sol", 1)), 1, Gen.VERSION)
	# Carte à l'endroit sur la planète ; absent (villes d'avant) : image miroir, gardée telle quelle.
	if bool(v.get("endroit", false)):
		out["endroit"] = true
	# Système planétaire : genre du corps et système (graine et niveau de la planète maison).
	# Absents des sauvegardes d'avant : la planète est alors la maison de son propre système.
	var ge := str(v.get("genre", ""))
	out["genre"] = ge if ge in Gen.GENRES and ge != "tellurique" else ""
	var sg = v.get("systeme", [])
	if typeof(sg) == TYPE_ARRAY and sg.size() == 2 and int(sg[1]) >= Gen.NIVEAU_MIN and int(sg[1]) <= Gen.NIVEAU_MAX:
		out["systeme"] = [int(sg[0]), int(sg[1])]
	else:
		out["systeme"] = [int(v.graine), niv]
	var pa := str(v.get("partie", ""))   # partie de l'écran d'accueil (parties.gd) ; absente des villes d'avant
	if pa != "" and pa.is_valid_filename():
		out["partie"] = pa
	return out


## Un cran de molette. Les pavés tactiles envoient beaucoup de fractions de cran (ev.factor) :
## chacune compte pour sa part, sinon le zoom s'emballe.
static func cran(ev: InputEventMouseButton, f: float) -> float:
	return pow(f, clampf(ev.factor, 0.02, 3.0)) if ev.factor > 0.0 else f
