extends RefCounted
## Ce que la cité de l'Âge III ajoute au village : le marché et ses prix, l'impôt, les caravanes et les cités
## voisines, l'alliance et ses renforts, les villages qui vivent seuls, la ferveur autour des temples ; ce que
## la ville de l'Âge IV vend de plus : biens d'artisans, livres, navires marchands ; et les camions de l'Âge VI. Les trains
## sont comptés ici et roulent dans vapeur.gd. Sans affichage. Les textes et les nombres sont dans age3.gd à age6.gd ; un
## bâtiment qui n'est pas en service n'y compte pas.

const Monde := preload("res://bench/ages/monde.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const RESSOURCES := ["nourriture", "bois", "pierre"]   # ce que le marché achète et vend
const BORD := 9.0                      # m du bord de la carte où une caravane disparaît
const RENFORT_LOIN := 70.0             # d'où arrivent les renforts (m)
const CHEZ := {"camion": "usine_mecanique", "train": "gare"}   # d'où partent ceux qui ne partent ni d'un marché ni d'un chantier naval

var village                            # village.gd
var cours := {"nourriture": 1.0, "bois": 1.0, "pierre": 1.0, "bien": 1.0, "livre": 1.0, "tissu": 1.0}   # prix, par rapport au prix normal
var achetes := {}                      # ressource → lots achetés, que l'on revendrait sans gain
var allie := ""                        # cité voisine, ou rien
var caravanes: Array[Dictionary] = []  # {n, m : d'où il part (voir CHEZ), vers, navire, genre : rien, galion, explorateur, camion ou train, etat : charge, part, loin, revient, pos, cap, chemin, pas, t, vitesse, s : m sur sa voie}
var _impot := 0.0                      # part de pièce déjà due
var _retour := {}                      # ressource → ce que son cours regagne par seconde
var _suivant := 1
var _temples := []                     # places des temples en service, relues à chaque pas
var _domaines := 0


# --- Le marché ---------------------------------------------------------------------------------------

## Part que les marchands gardent : rien une fois allié à un voisin.
func taxe() -> float:
	return 0.0 if allie != "" else Age3.TAXE


## Unités d'un lot, et ce qu'il vaut au prix normal.
static func lot(res: String) -> int:
	return Age4.LOT_BIENS if Age4.BIENS.has(res) else Age3.LOT


static func valeur(res: String) -> float:
	return Age4.valeur(res) if Age4.BIENS.has(res) else Age3.VALEUR


## Pièces reçues pour un lot vendu maintenant. Le prix bouge d'abord, et le gain des Réseaux marchands et des foires
## ne va pas à ce que l'on a acheté : le revendre ne rapporte jamais.
func prix_vente(res: String) -> int:
	return maxi(1, floori(valeur(res) * maxf(Age3.COURS_MIN, cours[res] * (1.0 - Age3.BOUGE)) * (1.0 - taxe()) * (reseaux() * village.commerce.ventes() if not achete(res) else 1.0)))


## On en a acheté, au marché ou par contrat.
func achete(res: String) -> bool:
	return achetes.has(res) or village.contrats.a_livre(res)


## Ce que les Réseaux marchands ajoutent à chaque vente, puis le Télégraphe, qui dit où l'on paie le mieux.
func reseaux() -> float:
	return (Age4.RESEAUX if village.sait("4A2") else 1.0) * (Age6.TELEGRAPHE if village.sait("6B2") else 1.0)


## Ce qu'un marchand de passage paie pour tant de lots : tant de fois le prix d'un jour ordinaire.
func prix_commande(res: String, lots: int) -> int:
	return Age4.COMMANDE_FOIS * lots * floori(valeur(res) * (1.0 - taxe()) * reseaux())


func prix_achat(res: String) -> int:
	return ceili(Age3.VALEUR * minf(Age3.COURS_MAX, cours[res] * (1.0 + Age3.BOUGE)) * (1.0 + taxe()))


## Pourquoi on ne peut pas vendre ou acheter ce lot dans ce marché ; vide si c'est possible.
func refuse(b: Dictionary, res: String, achat: bool) -> String:
	if not village.en_service(b):
		return "Inactif : " + village.defaut(b) if b.fini else "Le bâtiment n'est pas terminé"
	if village.crise.genre == "commerce":
		return "Commerce coupé : les marchands ne passent plus"
	if not achat:
		return village.manque_pour({res: lot(res)})
	if res == "nourriture" and village.gens.stock.nourriture + Age3.LOT > village.plafond():
		return "La réserve de nourriture est pleine"
	return village.manque_pour({"or": prix_achat(res)})


func echanger(b: Dictionary, res: String, achat: bool) -> bool:
	if refuse(b, res, achat) != "":
		return false
	var stock: Dictionary = village.gens.stock
	if achat:
		village.commerce.encaisser(-prix_achat(res))
		stock[res] += Age3.LOT
		cours[res] = minf(Age3.COURS_MAX, cours[res] * (1.0 + Age3.BOUGE))
		achetes[res] = int(achetes.get(res, 0)) + 1
	else:
		village.commerce.encaisser(prix_vente(res))
		stock[res] -= lot(res)
		cours[res] = maxf(Age3.COURS_MIN, cours[res] * (1.0 - Age3.BOUGE))
		if achetes.has(res):
			achetes[res] -= 1
			if achetes[res] <= 0:
				achetes.erase(res)
	_retour[res] = absf(cours[res] - 1.0) / (Age3.RETOUR_J * Age.JOUR)
	return true


# --- Le temps passe ------------------------------------------------------------------------------------

func avancer(dt: float) -> void:
	_temples = village.actifs("temple").map(func(b): return b.pos) if village.sait("3C3") else []
	for res in cours:
		if cours[res] != 1.0:
			cours[res] = move_toward(cours[res], 1.0, float(_retour.get(res, 0.0)) * dt)
			if cours[res] == 1.0:
				achetes.erase(res)
	_domaines = 0
	for b in village.actifs("bourg") if village.sait("3C2") else []:
		b.habitants = minf(Age3.DOMAINE, b.habitants + Age3.DOMAINE * dt / (Age3.DOMAINE_J * Age.JOUR))
		_domaines += int(b.habitants)
	if percoit():
		_impot += impots() * dt / Age.JOUR
		village.gens.stock["or"] += int(_impot)
		_impot -= int(_impot)
	for c in caravanes.duplicate():
		_mener(c, dt)
	_congedier()


## L'impôt rentre : la loi est connue, et un bâtiment civique en service la fait appliquer.
func percoit() -> bool:
	return village.sait("3B2") and not (village.actifs("civique") + village.actifs("intendance")).is_empty() and village.crise.genre != "commerce"


## Pièces par jour, quand il rentre.
func impots() -> float:
	return village.habitants() * Age3.IMPOT * (Age5.IMPOTS if village.sait("5C2") else 1.0)


## Habitants des villages, qui vivent seuls.
func domaines() -> int:
	return _domaines


## Ce que l'on produit ici, par rapport à ailleurs. Deux temples ne donnent pas plus qu'un.
func ferveur(p: Vector2) -> float:
	for t: Vector2 in _temples:
		if t.distance_to(p) <= Age3.TEMPLE_R:
			return Age3.FERVEUR
	return 1.0


# --- Les caravanes -------------------------------------------------------------------------------------

func places() -> int:
	return village.actifs("marche").size() * Age3.CARAVANES


func du_marche(n: int) -> Array:
	return caravanes.filter(func(c): return c.m == n)


## Les navires de ce chantier naval : marchands, ou galions.
func flotte(n: int, genre := "") -> Array:
	return caravanes.filter(func(c): return c.m == n and c.navire and c.genre == genre)


## Les camions de cette usine, le train de cette gare.
func convois_de(n: int, genre: String) -> Array:
	return caravanes.filter(func(c): return c.m == n and c.genre == genre)


## Une cité voisine, ou un port lointain : voir age3.gd et age5.gd.
static func ville(vers: String) -> Array:
	return Age3.VOISINES.get(vers, Age5.LOINTAINES.get(vers, []))


## Le numéro du prochain convoi.
func numero() -> int:
	_suivant += 1
	return _suivant - 1


func atteler(b: Dictionary, vers: String, navire := false, genre := "") -> void:
	var c := {"n": numero(), "m": b.n, "vers": vers, "navire": navire, "genre": genre, "etat": "charge", "pos": village.quai(b) if navire else _devant(b), "cap": b.tour if navire else 0.0, "chemin": PackedVector2Array(), "pas": 0, "t": 0.0, "vitesse": 0.0, "s": 0.0}
	caravanes.append(c)
	if genre == "train":               # déjà à quai
		village.vapeur.rouler(c, 0.0)
	village._dire("caravane", {"c": c})


## Il n'a plus d'où partir.
func retirer(c: Dictionary) -> void:
	caravanes.erase(c)
	village._dire("caravane_partie", {"c": c})


func _devant(b: Dictionary) -> Vector2:
	return village.monde.point_libre(village.devant(b))


## Ce que rapporte un voyage vers cette cité, taxe retirée ou non.
func gain(vers: String, navire := false, genre := "") -> int:
	return roundi(ville(vers)[3] * reseaux() * (Age4.NAVIRE if navire else 1) * {"galion": Age5.GALION, "camion": Age6.CAMION, "train": Age6.TRAIN}.get(genre, 1) / ((1.0 - Age3.TAXE) if allie == vers else 1.0))


## Par où l'on sort de la carte vers cette cité, depuis p.
func sortie(vers: String, p: Vector2, navire := false) -> Vector2:
	return bord(ville(vers)[1], p, navire)


## Secondes qu'il passe loin de la carte.
func absence(vers: String, navire: bool, genre := "") -> float:
	return float(ville(vers)[2]) * Age.JOUR * (Age5.EXPLORER_J if genre == "explorateur" else 1.0) / (Age5.VOILES if navire and village.sait("5D1") else 1.0)


## Le bord de la carte où l'on peut aller depuis p, le plus près de cette direction. Un navire suit la rivière, du
## côté où aucun pont ne la barre s'il y en a un.
func bord(voulu: float, p: Vector2, navire := false) -> Vector2:
	var monde: Monde = village.monde
	var z: int = monde.zone(p)
	var m: float = monde.cote * 0.5 - BORD
	var sous_un_pont := Vector2.INF
	for k in 72:
		@warning_ignore("integer_division")
		var u := Vector2.from_angle(voulu + (k + 1) / 2 * TAU / 72.0 * (1.0 if k % 2 == 0 else -1.0))
		if navire:
			var q: Vector2 = monde.eau_pres(u * m / maxf(absf(u.x), absf(u.y)), 8.0)
			var l: PackedVector2Array = monde.chemin_eau(p, q) if q != Vector2.INF else PackedVector2Array()
			if not l.is_empty() and not monde.sous_un_pont(p, l):
				return q
			if not l.is_empty() and sous_un_pont == Vector2.INF:
				sous_un_pont = q
			continue
		var c: Vector2i = monde.maille_libre(u * m / maxf(absf(u.x), absf(u.y)), 2, z)
		if c.x >= 0:
			return monde.centre(c)
	return sous_un_pont


func _partir(c: Dictionary, q: Vector2, etat: String) -> void:
	c.chemin = PackedVector2Array() if q == Vector2.INF else (village.monde.au_large(c.pos, village.monde.chemin_eau(c.pos, q)) if c.navire else village.monde.chemin(c.pos, q))
	c.pas = 0
	c.t = 0.0
	if not c.chemin.is_empty():
		c.etat = etat


## Ce qu'un camion attend pour repartir ; vide si rien ne l'arrête.
func attend(c: Dictionary) -> String:
	if not village.ouvert(c.m):
		return "l'usine n'est plus en service"
	if not village.crise.joignable(c.vers):
		return "la route est coupée"
	return "il manque du pétrole" if village.gens.stock.petrole < Age6.CARBURANT else ""


func _mener(c: Dictionary, dt: float) -> void:
	if c.genre == "train":
		village.vapeur.rouler(c, dt)
		return
	var avant: Vector2 = c.pos
	c.t += dt
	match c.etat:
		"charge":   # devant son marché ; sans route, elle attend
			if not village.batiments.has(c.m):   # le marché ou le chantier naval a été démoli : un autre, ou plus rien
				var autres: Array = village.actifs(CHEZ.get(c.genre, "chantier_naval" if c.navire else "marche"))
				if autres.is_empty():
					retirer(c)
					return
				c.m = autres[0].n
			if c.t >= 4.0 and village.ouvert(c.m) and village.crise.joignable(c.vers) and (c.genre != "camion" or attend(c) == ""):
				c.t = 0.0
				_partir(c, sortie(c.vers, c.pos, c.navire), "part")
				if c.etat == "part":
					if c.genre == "camion":
						village.gens.stock.petrole -= Age6.CARBURANT
					village.crise.circule()
		"part":
			if c.chemin.is_empty():
				c.etat = "charge"
			elif _suivre(c, dt):
				c.etat = "loin"
				c.t = 0.0
		"loin":
			if c.t >= absence(c.vers, c.navire, c.genre):
				c.etat = "revient"
				_reprendre(c)
		"revient":
			if c.chemin.is_empty():   # le chemin du retour est coupé : elle attend qu'il rouvre
				if c.t >= 5.0:
					c.t = 0.0
					_reprendre(c)
			elif _suivre(c, dt) and c.genre == "explorateur":
				caravanes.erase(c)
				village.royaume.decouvrir(c.vers)
			elif c.pas >= c.chemin.size():
				var n := gain(c.vers, c.navire, c.genre)
				village.commerce.encaisser(n)
				c.etat = "charge"
				c.t = 0.0
				village.crise.circule()
				village._dire("caravane_rentree", {"c": c, "or": n})
	c.vitesse = avant.distance_to(c.pos) / dt if dt > 0.0 else 0.0


## Un passage vient de disparaître : celles qui sont en route cherchent un autre chemin.
func rechercher_chemins() -> void:
	for c in caravanes:
		if c.etat in ["part", "revient"] and c.genre != "train":
			_reprendre(c)


func _reprendre(c: Dictionary) -> void:
	var chez := Vector2.INF
	if village.batiments.has(c.m):
		chez = village.quai(village.batiments[c.m]) if c.navire else _devant(village.batiments[c.m])
	elif c.navire:   # plus de chantier naval : il s'arrête où il est
		chez = c.pos
	else:
		chez = village.monde.site + Vector2(0.0, 9.0)
	_partir(c, sortie(c.vers, c.pos, c.navire) if c.etat == "part" else chez, c.etat)


func _allure(c: Dictionary) -> float:
	if c.navire:
		return Age4.NAVIRE_ALLURE * (Age5.VOILES if village.sait("5D1") else 1.0)
	return village.allure(c.pos) * {"explorateur": Age5.EXPLORATEUR_ALLURE, "camion": Age6.CAMION_ALLURE}.get(c.get("genre", ""), 1.0)


func _suivre(c: Dictionary, dt: float) -> bool:
	var reste: float = village.gens.VITESSE * _allure(c) * dt
	while c.pas < c.chemin.size():
		var d: Vector2 = c.chemin[c.pas] - c.pos
		var l := d.length()
		if l > 0.02:
			c.cap = lerp_angle(c.cap, atan2(d.x, d.y), 1.0 - exp(-5.0 * dt))
		if l > reste:
			c.pos += d / l * reste
			return false
		c.pos = c.chemin[c.pas]
		reste -= l
		c.pas += 1
	return true


# --- L'alliance -----------------------------------------------------------------------------------------

func allier(vers: String) -> void:
	allie = vers
	village._dire("alliance", {"vers": vers})


## Un raid commence : l'allié envoie ses combattants, du côté de sa cité. On les dirige comme les nôtres ; ils
## repartent ensuite, et ne comptent ni dans les habitants ni dans les logements.
func secourir() -> Array:
	var out := []
	if allie == "" or village.actifs("civique").is_empty():
		return out
	var monde: Monde = village.monde
	var z: int = monde.zone(monde.site + Vector2(0.0, 9.0))
	var u := Vector2.from_angle(Age3.VOISINES[allie][1])
	var q: Vector2 = monde.point_libre(monde.site + u * RENFORT_LOIN, z)
	if q == Vector2.INF:
		q = monde.site + Vector2(0.0, 9.0)
	for k in Age3.RENFORTS:
		out.append(village.gens.renforcer(monde.point_libre(q + Vector2.from_angle(k * 2.4) * 1.2 * sqrt(k), z), "defenseur"))
	village.gens.aller(out, monde.site + u * 16.0)
	village._dire("renforts", {"vers": allie, "nb": out.size()})
	return out


## Le raid est fini : chacun rentre chez lui.
func raccompagner() -> void:
	var l: Array = village.gens.gens.filter(func(p): return p.renfort)
	if not l.is_empty():
		var u := Vector2.from_angle(Age3.VOISINES.get(allie, Age3.VOISINES.korra)[1])
		village.gens.aller(l, village.monde.point_libre(village.monde.site + u * RENFORT_LOIN, village.monde.zone(l[0].pos)))


## Ceux qui n'ont plus rien à faire ici disparaissent, une fois sans ordre.
func _congedier() -> void:
	if village.gens.combat.en_cours():
		return
	for p in village.gens.gens.filter(func(q): return q.renfort and q.etat == "repos"):
		village.gens.quitter(p)


# --- Sauvegarde ----------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"cours": cours.duplicate(), "retour": _retour.duplicate(), "achetes": achetes.duplicate(), "allie": allie, "impot": _impot,
		"caravanes": caravanes.map(func(c): return {"m": c.m, "vers": c.vers, "navire": c.navire, "genre": c.genre, "etat": c.etat, "pos": [c.pos.x, c.pos.y], "cap": c.cap, "t": c.t, "s": c.s, "vitesse": c.vitesse if c.genre == "train" else 0.0})}


## Absent d'une partie d'avant la version 8. À appeler une fois les chemins calculés.
func lire(d: Dictionary) -> void:
	for res in cours:
		cours[res] = float((d.get("cours", {}) as Dictionary).get(res, 1.0))
	for res in d.get("retour", {}):
		_retour[res] = float(d.retour[res])
	for res in d.get("achetes", {}):   # absents avant la version 12
		achetes[res] = int(d.achetes[res])
	allie = str(d.get("allie", ""))
	_impot = float(d.get("impot", 0.0))
	for e in d.get("caravanes", []):
		if ville(e.vers).is_empty():
			continue
		var c := {"n": numero(), "m": int(e.m), "vers": str(e.vers), "navire": bool(e.get("navire", false)), "genre": str(e.get("genre", "")), "etat": str(e.etat), "pos": Vector2(e.pos[0], e.pos[1]), "cap": float(e.cap), "chemin": PackedVector2Array(), "pas": 0, "t": float(e.t), "vitesse": float(e.get("vitesse", 0.0)), "s": float(e.get("s", 0.0))}
		caravanes.append(c)
		if c.etat in ["part", "revient"] and c.genre != "train":
			_reprendre(c)
