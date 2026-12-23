extends RefCounted
## Itinéraires sur le réseau routier (phase 3a, demandée par le propriétaire le 5 décembre 2026).
##
## Le réseau est la grille des routes (rue, avenue, autoroute), une case = un nœud relié à ses
## quatre voisins routiers. Pour une case de départ, un parcours en largeur donne la distance
## (en cases) jusqu'à toutes les autres : c'est un « champ ». Les champs sont gardés en cache et
## partagés (domicile → tous les lieux de travail, lieu → tous les logements…). Le cache est
## vidé quand les routes changent.
##
## Phase 3b : sens uniques. Le graphe des véhicules est orienté (on ne prend pas une rue à
## contresens) ; un champ donne donc la distance de chaque case JUSQU'À la case visée (parcours
## en largeur à rebours). Les piétons marchent dans les deux sens : ils ont leur propre graphe
## non orienté et leur propre cache (walk_path).
##
## Coût : un champ ≈ 0,3 à 1 ms selon la taille du réseau. Au plus BUDGET nouveaux champs
## par image ; au-delà, dist() renvoie -2 (« pas encore calculé ») et l'appelant utilise une
## estimation à vol d'oiseau en attendant.

const BUDGET := 4                  # nouveaux champs calculés par image, au plus
const CACHE_MAX := 900             # champs gardés (≈ 4 Ko par millier de cases de route)

var game
var version := 0                   # augmente à chaque changement du réseau
var n := 0                         # cases de route
var _node_of := PackedInt32Array() # case de la carte → nœud (-1 si pas de route)
var _cell := PackedInt32Array()    # nœud → case de la carte
var _adj := PackedInt32Array()     # 4 voisins par nœud où l'on peut aller (-1 si aucun ou sens interdit)
var _adjp := PackedInt32Array()    # 4 voisins routiers, sans tenir compte des sens uniques
var directed := false              # au moins un sens unique
var _cache := {}                   # case visée → PackedInt32Array (distance de chaque nœud jusqu'à elle, -1 inaccessible)
var _cache_w := {}                 # idem pour les piétons (graphe non orienté)
var _order_w: Array = []
const WALK_CACHE := 200
const OPP := [1, 0, 3, 2]          # voisin opposé (ordre +x, −x, +z, −z)
var _order: Array = []             # ordre d'entrée dans le cache (les plus anciens sortent)
var _frame := -1
var _made := 0                     # champs calculés pendant l'image en cours
var fields_made := 0               # total (mesure)
var blocked := {}                  # I-06-03 : case → nombre d'épaves ou de chantiers (contournée par les véhicules)
var _bnodes := {}                  # mêmes cases, en nœuds du graphe (refait avec le graphe)


func setup(g) -> void:
	game = g


## I-06-03 (05_05 §C.6) : une épave ou un chantier bloque la case pour les nouveaux
## itinéraires de véhicules (les piétons passent). Les champs des véhicules sont refaits.
func block(cell: int) -> void:
	if cell < 0:
		return
	blocked[cell] = int(blocked.get(cell, 0)) + 1
	_refresh_blocked()


func unblock(cell: int) -> void:
	if not blocked.has(cell):
		return
	blocked[cell] = int(blocked[cell]) - 1
	if int(blocked[cell]) <= 0:
		blocked.erase(cell)
	_refresh_blocked()


func is_blocked(cell: int) -> bool:
	return blocked.has(cell)


func _refresh_blocked() -> void:
	_bnodes.clear()
	for c in blocked:
		if is_road(int(c)):
			_bnodes[_node_of[int(c)]] = true
	_cache.clear()
	_order.clear()


## Nouveau réseau : graphe reconstruit, cache vidé.
func rebuild() -> void:
	var N: int = game.N
	version += 1
	_cache.clear()
	_order.clear()
	_cache_w.clear()
	_order_w.clear()
	_node_of.resize(N * N)
	_node_of.fill(-1)
	_cell.clear()
	for idx in N * N:
		if game._road[idx] != 0:
			_node_of[idx] = _cell.size()
			_cell.append(idx)
	n = _cell.size()
	_adj.resize(n * 4)
	_adjp.resize(n * 4)
	# Ordre des voisins : +x, −x, +z, −z ; direction de circulation correspondante (city_sim) :
	# 0 +x, 2 −x, 1 +z, 3 −z.
	var ow: PackedByteArray = game._oneway if game._oneway.size() == N * N else PackedByteArray()
	directed = false
	for k in n:
		var idx: int = _cell[k]
		var x := idx % N
		_adjp[k * 4] = _node_of[idx + 1] if x + 1 < N else -1
		_adjp[k * 4 + 1] = _node_of[idx - 1] if x > 0 else -1
		_adjp[k * 4 + 2] = _node_of[idx + N] if idx + N < N * N else -1
		_adjp[k * 4 + 3] = _node_of[idx - N] if idx - N >= 0 else -1
		for j in 4:
			var nb := _adjp[k * 4 + j]
			_adj[k * 4 + j] = nb
			if nb >= 0 and not ow.is_empty():
				# Pas vers le voisin interdit si l'une des deux cases est à sens unique dans
				# l'autre sens.
				var opp: int = [2, 0, 3, 1][j] + 1
				if int(ow[idx]) == opp or int(ow[_cell[nb]]) == opp:
					_adj[k * 4 + j] = -1
					directed = true
	_refresh_blocked()   # I-06-03 : cases bloquées, en nœuds du nouveau graphe


func is_road(cell: int) -> bool:
	return cell >= 0 and cell < _node_of.size() and _node_of[cell] >= 0


func has_field(cell: int) -> bool:
	return _cache.has(cell)


func _budget_ok() -> bool:
	var f := Engine.get_process_frames()
	if f != _frame:
		_frame = f
		_made = 0
	return _made < BUDGET


## Champ des distances de chaque nœud jusqu'à « cell » (calculé si le budget de l'image le
## permet, sinon vide).
func field(cell: int, force := false) -> PackedInt32Array:
	if _cache.has(cell):
		return _cache[cell]
	if not is_road(cell) or (not force and not _budget_ok()):
		return PackedInt32Array()
	_made += 1
	fields_made += 1
	var d := _bfs(_node_of[cell], directed, false)
	_cache[cell] = d
	_order.append(cell)
	if _order.size() > CACHE_MAX:
		_cache.erase(_order.pop_front())
	return d


## Parcours en largeur depuis le nœud « s ». À rebours (reverse) sur le graphe orienté : on
## remonte vers les nœuds qui peuvent atteindre « s ». « walk » : graphe des piétons.
func _bfs(s: int, reverse: bool, walk: bool) -> PackedInt32Array:
	var d := PackedInt32Array()
	d.resize(n)
	d.fill(-1)
	var q := PackedInt32Array()
	q.resize(n)
	d[s] = 0
	q[0] = s
	var head := 0
	var tail := 1
	while head < tail:
		var cur := q[head]
		head += 1
		var nd := d[cur] + 1
		var b := cur * 4
		for k in 4:
			var nb := _adjp[b + k]
			if nb < 0 or d[nb] >= 0:
				continue
			# À rebours : on peut venir de « nb » vers « cur » si le pas inverse est permis.
			if reverse and not walk and _adj[nb * 4 + OPP[k]] != cur:
				continue
			if not walk and not _bnodes.is_empty() and _bnodes.has(nb):
				continue   # I-06-03 : case bloquée (épave, chantier) contournée
			d[nb] = nd
			q[tail] = nb
			tail += 1
	return d


## Lot 5+ (I-05-01, 05_04 §C.2, P5.4-D3) : recherche en largeur multi-sources sur le graphe non
## orienté (un service atteint ses usagers dans les deux sens d'une rue). « sources » : cases de
## route. Renvoie [distance de chaque nœud à la source la plus proche (−1 : inaccessible),
## indice dans « sources » de cette source (−1)]. À égalité, la première source de la liste.
func multi_source_dist(sources: PackedInt32Array) -> Array:
	var d := PackedInt32Array()
	d.resize(n)
	d.fill(-1)
	var src := PackedInt32Array()
	src.resize(n)
	src.fill(-1)
	var q := PackedInt32Array()
	q.resize(n)
	var tail := 0
	for k in sources.size():
		var cell := sources[k]
		if not is_road(cell):
			continue
		var s := _node_of[cell]
		if d[s] >= 0:
			continue
		d[s] = 0
		src[s] = k
		q[tail] = s
		tail += 1
	var head := 0
	while head < tail:
		var cur := q[head]
		head += 1
		var nd := d[cur] + 1
		var sk := src[cur]
		var b := cur * 4
		for j in 4:
			var nb := _adjp[b + j]
			if nb < 0 or d[nb] >= 0:
				continue
			d[nb] = nd
			src[nb] = sk
			q[tail] = nb
			tail += 1
	return [d, src]


## Nœud de la case « cell » (−1 si ce n'est pas une route).
func node_of(cell: int) -> int:
	return _node_of[cell] if cell >= 0 and cell < _node_of.size() else -1


## Distance en cases de route de « a » à « b » (sens uniques respectés) : -1 si inaccessible,
## -2 si aucun champ n'est encore disponible (budget de l'image épuisé).
func dist(a: int, b: int, force := false) -> int:
	if not is_road(a) or not is_road(b):
		return -1
	if _cache.has(b):
		return _cache[b][_node_of[a]]
	if not directed and _cache.has(a):
		return _cache[a][_node_of[b]]   # sans sens unique, la distance est la même dans les deux sens
	var f := field(b, force)
	if f.is_empty():
		return -2
	return f[_node_of[a]]


## Estimation à vol d'oiseau (en cases, détours compris) quand le champ n'est pas prêt.
@warning_ignore("integer_division")
func estimate(a: int, b: int) -> int:
	var N: int = game.N
	return int(round((absi(a % N - b % N) + absi(a / N - b / N)) * 1.25))


## Distance connue ou estimée (jamais -2) ; -1 si inaccessible.
func dist_or_estimate(a: int, b: int) -> int:
	var d := dist(a, b)
	return estimate(a, b) if d == -2 else d


## Itinéraire case par case de « a » vers « b » (cases de la carte), vide si inaccessible.
func path(a: int, b: int) -> PackedInt32Array:
	return _descend(a, field(b, true), _adj)


## Itinéraire à pied (les piétons ignorent les sens uniques).
func walk_path(a: int, b: int) -> PackedInt32Array:
	if not directed:
		return path(a, b)
	var f: PackedInt32Array
	if _cache_w.has(b):
		f = _cache_w[b]
	elif is_road(b):
		f = _bfs(_node_of[b], false, true)
		_cache_w[b] = f
		_order_w.append(b)
		if _order_w.size() > WALK_CACHE:
			_cache_w.erase(_order_w.pop_front())
	return _descend(a, f, _adjp)


func _descend(a: int, f: PackedInt32Array, adj: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	if f.is_empty() or not is_road(a) or f[_node_of[a]] < 0:
		return out
	var cur: int = _node_of[a]
	out.append(_cell[cur])
	var guard := 0
	while f[cur] > 0 and guard < n:
		guard += 1
		var best := -1
		for k in 4:
			var nb := adj[cur * 4 + k]
			if nb >= 0 and f[nb] == f[cur] - 1:
				best = nb
				break
		if best < 0:
			break
		cur = best
		out.append(_cell[cur])
	return out
