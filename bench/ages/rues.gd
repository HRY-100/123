extends RefCounted
## À partir de l'Âge IV, la ville se refait rue par rue à chaque passage d'âge : dans chaque zone, du monument
## vers le bord, en quatre jours, contre un peu de pierre. Les habitants y restent chez eux et gardent leur
## travail ; l'aspect seul change. Avec l'Administration (Âge V), trois rues à la fois. Une rue en retard d'un âge
## passe tout de suite au plus récent. Une maison posée à la main change avec la rue si elle est prise dans une
## zone. Le joueur peut mettre en pause. Sans affichage. Les nombres sont dans age4.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const AUTOUR: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]

var village                            # village.gd
var reste := {}                        # zone → rues à refaire, dans l'ordre ; une rue : les numéros de ses maisons
var pas := {}                          # zone → secondes par rue
var faites := 0
var total := 0
var pause := false
var _t := {}                           # zone → secondes passées sur ses premières rues ; absent : rien n'est payé
var _ensemble := {}                    # zone → combien de rues à la fois


## Un âge vient de passer : la ville est à refaire.
func commencer() -> void:
	for type in _t:   # des rues payées et pas finies : leur prix est rendu, elles sont à refaire autrement
		village._payer(_prix(_en_travaux(type)), 1)
	reste = {}
	pas = {}
	_t = {}
	_ensemble = {}
	faites = 0
	total = 0
	for type in Age3.ZONES:
		var l := decouper(type)
		if not l.is_empty():
			reste[type] = l
			pas[type] = Age4.RUES_J * Age.JOUR / l.size()
			total += l.size()


func en_cours() -> bool:
	return not reste.is_empty()


## Les rues que l'on refait en ce moment dans cette zone, ou les n premières.
func _en_travaux(type: String, n := 0) -> Array:
	return (reste[type] as Array).slice(0, n if n > 0 else int(_ensemble.get(type, 1)))


## Ce que l'on voit de cette maison : 0 telle qu'elle est, 1 en charpente, 2 déjà refaite. Dans une rue en
## travaux, l'une après l'autre.
func etape(b: Dictionary) -> int:
	for type in _t:
		for rue: Array in _en_travaux(type):
			var i := rue.find(b.n)
			if i >= 0:
				var x: float = _t[type] / float(pas[type]) - 0.7 * i / rue.size()
				return 0 if x < 0.0 else (1 if x < 0.3 else 2)
	return 0


## Les maisons des rues en travaux.
func chantiers() -> Array:
	var l := []
	for type in _t:
		for rue in _en_travaux(type):
			l.append_array(rue.filter(func(n): return village.batiments.has(n)))
	return l


## Ce qui manque de pierre pour la rue suivante ; 0 si rien n'attend.
func manque() -> int:
	for type in reste:
		if not _t.has(type):
			var faut: int = _prix(_en_travaux(type, 1)).pierre - int(village.gens.stock.pierre)
			if faut > 0:
				return faut
	return 0


func _prix(rues: Array) -> Dictionary:
	return Age4.prix_rue(rues.reduce(func(nb, rue): return nb + rue.filter(func(n): return village.batiments.has(n)).size(), 0))


func avancer(dt: float) -> void:
	if pause:
		return
	for type in reste.keys():
		if not _t.has(type):
			var nb: int = mini(Age5.CHANTIERS if village.sait("5C1") else 1, reste[type].size())
			while nb > 1 and village.manque_pour(_prix(_en_travaux(type, nb))) != "":
				nb -= 1
			var prix := _prix(_en_travaux(type, nb))
			if village.manque_pour(prix) != "":
				continue
			village._payer(prix)
			_t[type] = 0.0
			_ensemble[type] = nb
			for rue in _en_travaux(type):
				village._dire("rue_commence", {"type": type, "rue": rue})
		_t[type] += dt
		if _t[type] < pas[type]:
			continue
		var l := []
		for rue in _en_travaux(type):
			faites += 1
			for n in rue:
				if village.batiments.has(n):
					village.batiments[n].refait = village.age
					l.append(village.batiments[n])
		reste[type] = reste[type].slice(_ensemble.get(type, 1))
		_t.erase(type)
		_ensemble.erase(type)
		if reste[type].is_empty():
			reste.erase(type)
		village._dire("rue_refaite", {"type": type, "bats": l, "reste": total - faites})


# --- Les rues ------------------------------------------------------------------------------------------

## Les maisons de cette zone encore à refaire, rue par rue, du monument vers le bord. Une rue va d'un carrefour
## à l'autre ; celles qu'aucune route ne touche viennent en dernier.
func decouper(type: String) -> Array:
	var routes = village.routes
	var zones = village.zones
	var loin := _distances(type)
	var troncons := _troncons()
	var groupes := {}
	for b in village.batiments.values():
		if not village.se_refait(b.type) or b.get("refait", 0) >= village.age:
			continue
		if b.type != Age3.ZONES[type].bat and (b.type != "maison" or zones.en(b.pos) != type):
			continue
		var pres := Vector2i(-1, -1)
		for c in routes.terrain(b, 1):
			if loin.has(c) and (pres.x < 0 or loin[c] < loin[pres]):
				pres = c
		var cle: int = troncons.get(pres, -1) if pres.x >= 0 else -2
		if not groupes.has(cle):
			groupes[cle] = []
		groupes[cle].append([int(loin.get(pres, 1000000)), b.n])
	var l := []
	for cle in groupes:
		var g: Array = groupes[cle]
		g.sort()
		for k in range(0, g.size(), Age4.RUE_MAX):
			l.append(g.slice(k, k + Age4.RUE_MAX))
	l.sort_custom(func(a, b): return a[0] < b[0])
	return l.map(func(g): return g.map(func(x): return x[1]))


## Maille de route → pas depuis le monument de la zone, en suivant la route ; depuis le centre s'il n'y en a pas.
func _distances(type: String) -> Dictionary:
	var routes = village.routes
	var l: Array = village.actifs(Age3.ZONES[type].monument)
	var file := []
	for b in l if not l.is_empty() else [village.batiments[0]]:
		file.append_array(routes.terrain(b, 1).filter(func(c): return routes.reliees.has(c)))
	var d := {}
	for c in file:
		d[c] = 0
	var i := 0
	while i < file.size():
		var c: Vector2i = file[i]
		i += 1
		for u in AUTOUR:
			if routes.reliees.has(c + u) and not d.has(c + u):
				d[c + u] = d[c] + 1
				file.append(c + u)
	return d


## Maille de route → numéro de son tronçon, d'un carrefour à l'autre.
func _troncons() -> Dictionary:
	var l: Dictionary = village.routes.reliees
	var croix := {}
	for c in l:
		var bras := 0
		for k in AUTOUR.size():   # suites de mailles voisines, en faisant le tour
			bras += int(l.has(c + AUTOUR[k]) and not l.has(c + AUTOUR[k - 1]))
		if bras >= 3:
			croix[c] = true
	var out := {}
	var n := 0
	for c in l:
		if out.has(c) or croix.has(c):
			continue
		n += 1
		out[c] = n
		var file := [c]
		while not file.is_empty():
			var q: Vector2i = file.pop_back()
			for u in AUTOUR:
				if l.has(q + u) and not out.has(q + u) and not croix.has(q + u):
					out[q + u] = n
					file.append(q + u)
	for c in croix:   # un carrefour suit l'une de ses rues
		for u in AUTOUR:
			if out.has(c + u) and not croix.has(c + u):
				out[c] = out[c + u]
				break
	return out


# --- Sauvegarde ------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"reste": reste.duplicate(true), "pas": pas.duplicate(), "t": _t.duplicate(), "ensemble": _ensemble.duplicate(), "faites": faites, "total": total, "pause": pause}


## Absente d'une partie d'avant la version 11.
func lire(d: Dictionary) -> void:
	for type in d.get("reste", {}):
		reste[str(type)] = d.reste[type].map(func(r): return r.map(func(n): return int(n)))
		pas[str(type)] = float(d.pas[type])
	for type in d.get("t", {}):
		_t[str(type)] = float(d.t[type])
	for type in d.get("ensemble", {}):   # absent avant la version 17
		_ensemble[str(type)] = int(d.ensemble[type])
	faites = int(d.get("faites", 0))
	total = int(d.get("total", 0))
	pause = bool(d.get("pause", false))
