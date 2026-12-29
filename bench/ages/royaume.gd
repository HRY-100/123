extends RefCounted
## Ce que la ville de l'Âge V a au-delà de ses murs et dans ses coffres : les gisements de charbon que les Sciences
## marquent, les régions que l'explorateur découvre et leurs ports, l'emprunt de la banque ; et à l'Âge VI, les gisements de
## pétrole. Sans affichage. L'explorateur et les galions voyagent dans cite.gd ; les nombres sont dans age5.gd et age6.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const ECART := 70.0                    # entre deux gisements (m) [PI]

var village                            # village.gd
var charbon: Array[Vector2] = []       # gisements marqués
var petrole: Array[Vector2] = []
var regions: Array = []                # régions découvertes, dans l'ordre
var du := 0                            # pièces à rendre à la banque
var _par_jour := 0.0
var _part := 0.0                       # part de pièce, et ce que la caisse vide n'a pas pu rendre
var _rendu := 0                        # depuis l'emprunt


func avancer(dt: float) -> void:
	if du <= 0:
		return
	_part = minf(_part + _par_jour * dt / Age.JOUR, float(du))
	var n: int = mini(int(_part), int(village.gens.stock["or"]))
	village.gens.stock["or"] -= n
	village.commerce.compter_sortie(n)
	_part -= n
	du -= n
	_rendu += n
	if du == 0:
		_part = 0.0
		village._dire("emprunt_rendu", {"or": _rendu})


# --- L'emprunt --------------------------------------------------------------------------------------------

## Pièces qui rentrent chaque jour : l'impôt, et ce que le commerce rapporte.
func revenu() -> int:
	return roundi((village.cite.impots() if village.cite.percoit() else 0.0) + maxf(0.0, village.commerce.moyenne()))


## Ce que la banque prête en ce moment.
func offre() -> int:
	return maxi(Age5.EMPRUNT_MIN, snappedi(revenu() * Age5.EMPRUNT_J, 10))


## Ce qu'il faudra rendre pour tant de pièces.
static func a_rendre(n: int) -> int:
	return ceili(n * (1.0 + Age5.INTERET))


## Pourquoi on ne peut pas emprunter ici ; vide si c'est possible.
func refuse_emprunt(b: Dictionary) -> String:
	if not village.en_service(b):
		return "Inactif : " + village.defaut(b) if b.fini else "Le bâtiment n'est pas terminé"
	if not village.sait("5C3"):
		return "Demande : " + village.nom("5C3")
	return "Encore %s pièces à rendre" % village.milliers(du) if du > 0 else ""


func emprunter(b: Dictionary) -> bool:
	if refuse_emprunt(b) != "":
		return false
	var n := offre()
	village.gens.stock["or"] += n
	du = a_rendre(n)
	_par_jour = du / Age5.RENDRE_J
	_part = 0.0
	_rendu = 0
	village._dire("emprunt", {"or": n, "du": du})
	return true


## Pièces rendues chaque jour.
func par_jour() -> int:
	return ceili(_par_jour) if du > 0 else 0


# --- Les régions lointaines ------------------------------------------------------------------------------------

## La région que cherchera le prochain explorateur ; vide s'il n'y en a plus.
func prochaine() -> String:
	var la: Array = village.cite.caravanes.filter(func(c): return c.genre == "explorateur").map(func(c): return c.vers)
	for r in Age5.LOINTAINES:
		if not r in regions and not r in la:
			return r
	return ""


func en_route() -> Dictionary:
	for c in village.cite.caravanes:
		if c.genre == "explorateur":
			return c
	return {}


## Pourquoi un explorateur ne peut pas partir ; vide si c'est possible.
func refuse_explorateur() -> String:
	if regions.size() >= Age5.LOINTAINES.size():
		return "Toutes les régions sont connues"
	return "Un explorateur est déjà parti" if not en_route().is_empty() or village._attendus("explorateur") > 0 else ""


func decouvrir(region: String) -> void:
	if not region in regions:
		regions.append(region)
		village._dire("region", {"vers": region})


# --- Le charbon et le pétrole ----------------------------------------------------------------------------------------

## Les gisements marqués de cette matière.
func gisements(res: String) -> Array[Vector2]:
	return petrole if res == "petrole" else charbon


## Ce bâtiment est posé sur un gisement.
func sous(res: String, p: Vector2) -> bool:
	return gisements(res).any(func(q): return q.distance_to(p) < 1.0)


## Le gisement le plus proche, à moins de r m ; Vector2.INF s'il n'y en a pas.
func pres(res: String, p: Vector2, r := INF) -> Vector2:
	var mieux := Vector2.INF
	for q in gisements(res):
		if q.distance_to(p) < minf(r, mieux.distance_to(p) if mieux != Vector2.INF else INF):
			mieux = q
	return mieux


## Les Sciences marquent les gisements de charbon, le Moteur thermique ceux de pétrole : toujours les mêmes sur une carte,
## si rien n'y est bâti.
func reveler(res := "charbon") -> void:
	var la := gisements(res)
	if not la.is_empty():
		return
	var nombre: int = Age6.PETROLE if res == "petrole" else Age5.CHARBON
	var loin: Array = Age6.PETROLE_LOIN if res == "petrole" else Age5.CHARBON_LOIN
	var monde = village.monde
	var alea := RandomNumberGenerator.new()
	alea.seed = hash([monde.alea.seed, res])
	if alea.randi() % (Age6.PETROLE_SANS if res == "petrole" else Age5.CHARBON_SANS) > 0:
		var ici: int = monde.zone(monde.site + Vector2(0.0, 9.0))
		var bord: float = monde.cote * 0.5 - 16.0
		for _essai in 900:
			if la.size() >= nombre:
				break
			var q: Vector2 = monde.site + Vector2.from_angle(alea.randf() * TAU) * alea.randf_range(loin[0], loin[1])
			if maxf(absf(q.x), absf(q.y)) < bord and monde.zone(q) == ici and _nu(q) and not (charbon + petrole).any(func(o): return o.distance_to(q) < ECART):
				la.append(monde.centre(monde.maille(q)))
	village.zones.perimer()
	village._dire("charbon", {"nb": la.size(), "res": res})


## Ni arbre, ni pierre, ni mur, ni route, ni zone, ni eau à la ronde.
func _nu(q: Vector2) -> bool:
	var monde = village.monde
	var c: Vector2i = monde.maille(q)
	var k := int(Age5.CHARBON_R / monde.PAS)
	for y in range(-k, k + 1):
		for x in range(-k, k + 1):
			var m := c + Vector2i(x, y)
			if not monde.libre(m) or village.routes.mailles.has(m) or village.zones.mailles.has(m) or village.vapeur.rails.has(m):
				return false
	return true


# --- Sauvegarde --------------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"charbon": charbon.map(func(q): return [q.x, q.y]), "petrole": petrole.map(func(q): return [q.x, q.y]), "regions": regions.duplicate(), "du": du, "par_jour": _par_jour, "part": _part, "rendu": _rendu}


## Absent d'une partie d'avant la version 17.
func lire(d: Dictionary) -> void:
	charbon.assign(d.get("charbon", []).map(func(q): return Vector2(q[0], q[1])))
	petrole.assign(d.get("petrole", []).map(func(q): return Vector2(q[0], q[1])))   # absent avant la version 22
	regions = d.get("regions", []).map(func(r): return str(r)).filter(func(r): return Age5.LOINTAINES.has(r))
	du = int(d.get("du", 0))
	_par_jour = float(d.get("par_jour", 0.0))
	_part = float(d.get("part", 0.0))
	_rendu = int(d.get("rendu", 0))
