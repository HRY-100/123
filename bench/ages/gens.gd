extends RefCounted
## Les personnes du camp et leurs ordres, comme dans Age of Empires : elles vont où on leur
## dit, récoltent, bâtissent, cultivent, élèvent, capturent, rapportent au dépôt le plus proche et
## reprennent d'elles-mêmes. Sans affichage. Ce que les évolutions changent est dans village.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Village := preload("res://bench/ages/village.gd")
const Age2 := preload("res://bench/ages/age2.gd")

const VITESSE := 3.0          # m/s [PI] : 20 par minute quand la ressource est à 30 m (règle de l'arbre)
const VOL_S := 0.45           # vol de la lance
const CHERCHE := 45.0         # ressource épuisée : on cherche la même à moins de… (m) [PI]
const VIE := 25               # points de vie [PI] : rien ne blesse encore
const NOMS := [["Aro", false], ["Buna", true], ["Dagan", false], ["Ilma", true], ["Koro", false], ["Neya", true], ["Taum", false], ["Wena", true]]   # [PI]
## Celles qui rejoignent le camp : une racine, puis « a » pour une femme et « o » pour un homme [PI].
const RACINES := ["Ag", "Bel", "Dar", "En", "Gor", "Hal", "Ir", "Jen", "Kel", "Lun", "Mar", "Nor", "Or", "Pel", "Ran", "Sel", "Tor", "Ul", "Var", "Yen", "Zel", "Bran", "Ten", "Sor", "Mil", "Ket"]
const MODES := {"recolter": "", "cultiver": "parcelles", "elever": "ferme"}   # travaux où l'on rapporte une charge


class Personne extends RefCounted:
	var n := 0
	var nom := ""
	var femme := false
	var ancetre := ""                   # Âge II : de qui elle descend, au camp de l'Âge I
	var pos := Vector2.ZERO
	var cap := 0.0                      # vers où elle regarde (0 = +Z)
	var etat := "repos"                 # repos, marche, vers, travail, retour, chasse, capture, mene
	var ordre := {}                     # ordre en cours
	var file: Array = []                # ordres suivants (Maj + clic droit)
	var chemin := PackedVector2Array()
	var pas := 0
	var place := Vector2.INF            # endroit où elle travaille
	var charge := 0
	var porte := ""                     # genre de ce qu'elle porte
	var temps := 0.0                    # temps du geste en cours
	var refaire := 0.0                  # chasse : prochain calcul du chemin ; champ : prochain pas de côté
	var vie := VIE
	var vitesse := 0.0                  # vitesse réelle, pour l'animation

	func genre() -> String:             # ce qu'elle récolte
		return str(ordre.get("genre", ""))

	func bat() -> int:                  # bâtiment où elle travaille, −1 sinon
		return int(ordre.get("b", -1))


var monde: Monde
var village: Village
var gens: Array[Personne] = []
var stock := {Monde.RES_NOURRITURE: 0, Monde.RES_BOIS: 0, Monde.RES_PIERRE: 0}
var lances: Array[Dictionary] = []     # en l'air : {de, animal, t}
var sur := Callable()                  # (événement, données) : affichage et interface


func creer() -> void:
	for k in NOMS.size():
		var p := _nouvelle()
		var a := PI * 0.5 + (k - 3.5) * 0.42      # en arc devant la tente, autour du feu
		p.pos = monde.site + Monde.FEU + Vector2(cos(a), sin(a)) * 3.4
		p.cap = atan2(-cos(a), -sin(a))


func _nouvelle() -> Personne:
	var p := Personne.new()
	p.n = gens.size() + 1
	_nommer(p)
	gens.append(p)
	return p


## Prénom et sexe de la n-ième personne, selon l'âge. Jamais deux fois le même prénom jusqu'à 60.
func _nommer(p: Personne) -> void:
	var k := p.n - 1
	if village.age == 1 and k < NOMS.size():
		p.nom = NOMS[k][0]
		p.femme = NOMS[k][1]
		return
	if village.age == 1:
		k -= NOMS.size()
	p.femme = k % 2 == 0
	var racines: Array = RACINES if village.age == 1 else Age2.RACINES
	@warning_ignore("integer_division")
	p.nom = racines[(k / 2) % racines.size()] + (["a", "o"] if village.age == 1 else ["ila", "un"])[int(not p.femme)]


## Passage d'âge : chacun est remplacé par un descendant, à la même place et au même travail.
func generations() -> void:
	for p in gens:
		p.ancetre = p.nom
		p.vie = VIE
		_nommer(p)


## Une personne nomade rejoint le camp devant ce bâtiment, puis va au point de ralliement.
func accueillir(b: Dictionary) -> Personne:
	var p := _nouvelle()
	var devant := monde.site + Vector2(0.0, 9.0) if b.type == "tente" else Vector2(b.pos) + Vector2(0.0, float(village.infos(b).barre) + 1.0)
	p.pos = monde.point_libre(devant + Vector2.from_angle(p.n * 2.4) * 0.8)
	var r: Dictionary = b.ralliement
	if r.has("g") and monde.gisements.has(r.g):
		recolter([p], monde.gisements[r.g])
	elif r.has("b") and village.batiments.has(r.b):
		employer([p], village.batiments[r.b])
	elif r.has("genre"):   # la ressource du ralliement est épuisée : la même, tout près
		p.ordre = {"type": "recolter", "g": 0, "genre": r.genre, "pos": r.pos}
		_chercher(p)
	elif r.has("pos"):
		aller([p], r.pos)
	return p


func personne(n: int) -> Personne:
	return gens[n - 1] if n >= 1 and n <= gens.size() else null


func _dire(quoi: String, d := {}) -> void:
	if sur.is_valid():
		sur.call(quoi, d)


# --- Ordres ------------------------------------------------------------------------------

## Déplacement groupé : chacun reçoit sa place autour du point visé, en rangs serrés.
func aller(qui: Array, but: Vector2, ajouter := false) -> void:
	if qui.is_empty():
		return
	var milieu := Vector2.ZERO
	for p: Personne in qui:
		milieu += _depart(p, ajouter)
	milieu /= qui.size()
	var avant := (but - milieu).normalized()
	if avant == Vector2.ZERO:
		avant = Vector2.DOWN
	var droite := Vector2(-avant.y, avant.x)
	var front := ceili(sqrt(qui.size() * 1.6)) if qui.size() > 1 else 1
	var places := []
	for k in qui.size():
		@warning_ignore("integer_division")
		var rang := k / front
		var dans := mini(front, qui.size() - rang * front)
		places.append(but + droite * ((k % front) - (dans - 1) * 0.5) * 1.6 - avant * rang * 1.6)
	# Les plus à droite vont à droite, les plus avancés devant : personne ne se croise.
	var reste := qui.duplicate()
	for q: Vector2 in places:
		var mieux: Personne = reste[0]
		var dmin := INF
		for p: Personne in reste:
			var r := _depart(p, ajouter) - milieu
			var d := (r - (q - but)).length_squared()
			if d < dmin:
				dmin = d
				mieux = p
		reste.erase(mieux)
		ordonner(mieux, {"type": "aller", "pos": q}, ajouter)


func _depart(p: Personne, ajouter: bool) -> Vector2:
	if ajouter and not p.file.is_empty() and p.file[-1].has("pos"):
		return p.file[-1].pos
	return p.pos


## Le travail que l'on fait à ce bâtiment : le bâtir, le cultiver, y soigner les bêtes, y déposer.
func employer(qui: Array, b: Dictionary, ajouter := false) -> void:
	if not b.fini:
		_au_batiment("batir", qui, b, ajouter)
	elif b.type == "parcelles":
		_au_batiment("cultiver", qui, b, ajouter)
	elif b.type == "ferme":
		_au_batiment("elever", qui, b, ajouter)
	else:
		var charges := qui.filter(func(p): return p.charge > 0 and p.porte in village.infos(b).depots)
		deposer(charges, ajouter, b.n)
		aller(qui.filter(func(p): return not p in charges), b.pos + Vector2(0.0, village.infos(b).demi + 1.0), ajouter)


func _au_batiment(type: String, qui: Array, b: Dictionary, ajouter: bool) -> void:
	for p: Personne in qui:
		var o := {"type": type, "b": b.n, "pos": b.pos}
		if type != "batir":
			o["genre"] = "grain" if type == "cultiver" else "lait"
		ordonner(p, o, ajouter)


## Capture vivante ; une seule personne par bête, les autres prennent les suivantes du troupeau.
func capturer(qui: Array, a: Dictionary, ajouter := false) -> void:
	var betes := monde.animaux.filter(func(b): return b.espece == "chevre" and Monde.sauvage(b) and b.pos.distance_to(a.pos) < CHERCHE)
	betes.sort_custom(func(x, y): return x.pos.distance_squared_to(a.pos) < y.pos.distance_squared_to(a.pos))
	for k in qui.size():
		var b: Dictionary = betes[mini(k, betes.size() - 1)] if not betes.is_empty() else a
		ordonner(qui[k], {"type": "capturer", "a": b.n, "pos": b.pos}, ajouter)


func recolter(qui: Array, g: Dictionary, ajouter := false) -> void:
	for p: Personne in qui:
		ordonner(p, {"type": "recolter", "g": g.n, "genre": g.genre, "pos": g.pos}, ajouter)


func chasser(qui: Array, a: Dictionary, ajouter := false) -> void:
	for p: Personne in qui:
		ordonner(p, {"type": "chasser", "a": a.n, "genre": "viande", "espece": a.espece, "pos": a.pos}, ajouter)


## voulu : dépôt désigné par le joueur ; sinon le plus proche qui convient.
func deposer(qui: Array, ajouter := false, voulu := -1) -> void:
	for p: Personne in qui:
		var o := {"type": "deposer", "pos": village.depot(p.pos, p.porte, voulu)[1], "b": voulu}
		if p.ordre.has("genre") and p.charge > 0:   # après le dépôt, elle reprend son travail
			o["reprendre"] = p.ordre.get("reprendre", p.ordre).duplicate()
			o["genre"] = p.genre()
		ordonner(p, o, ajouter)


func arreter(qui: Array) -> void:
	for p: Personne in qui:
		p.file.clear()
		_lacher(p)
		_repos(p)


func ordonner(p: Personne, o: Dictionary, ajouter := false) -> void:
	if ajouter and not p.ordre.is_empty():
		p.file.append(o)
		return
	p.file.clear()
	_commencer(p, o)


func _repos(p: Personne) -> void:
	p.ordre = {}
	p.etat = "repos"
	p.chemin.clear()
	p.place = Vector2.INF
	p.temps = 0.0


func _suivant(p: Personne) -> void:
	if p.file.is_empty():
		_repos(p)
	else:
		_commencer(p, p.file.pop_front())


func _commencer(p: Personne, o: Dictionary) -> void:
	if o.type != "mener":
		_lacher(p)
	p.ordre = o
	p.place = Vector2.INF
	p.temps = 0.0
	match o.type:
		"aller":
			var q := monde.point_libre(o.pos, monde.zone(p.pos))
			if q == Vector2.INF or not _marcher_vers(p, q):
				_dire("impossible", {"p": p})
				_suivant(p)
				return
			p.etat = "marche"
		"recolter":
			if not monde.gisements.has(o.g):
				_chercher(p)
				return
			_approcher(p, monde.gisements[o.g])
		"chasser":
			var a := monde.animal(o.a)
			if a.is_empty() or a.mort:
				_apres_la_chasse(p, a)
				return
			p.etat = "chasse"
			p.refaire = 0.0
		"deposer":
			_rentrer(p)
		"batir", "cultiver", "elever":
			var b: Dictionary = village.batiments.get(o.b, {})
			if b.is_empty() or (o.type == "batir") == b.fini:
				_suivant(p)
				return
			_approcher_batiment(p, b)
		"capturer":
			var a := monde.animal(o.a)
			if a.is_empty() or not Monde.sauvage(a):
				_bete_suivante(p)
				return
			if not _peut_mener(p):
				return
			p.etat = "capture"
			p.refaire = 0.0
		"mener":
			_mener(p)


## Personnes dont l'ordre en cours est ce travail, dans ce bâtiment.
func _attaches(b: Dictionary, type: String, sauf: Personne = null) -> Array:
	return gens.filter(func(q): return q != sauf and q.ordre.get("type", "") == type and q.bat() == b.n)


## Au travail dans ce bâtiment : arrivées au moins une fois, même parties déposer.
func occupes(n: int, type: String) -> int:
	return gens.filter(func(q): return q.ordre.get("la", false) and q.ordre.type == type and q.bat() == n).size()


func _places_max(type: String) -> int:
	return {"cultiver": village.par_parcelle(), "elever": 4}.get(type, 999)


func _approcher_batiment(p: Personne, b: Dictionary) -> void:
	var type: String = p.ordre.type
	var autres := _attaches(b, type, p)
	var q := Vector2.INF
	if autres.size() < _places_max(type):
		q = village.place(b, p.pos, autres.map(func(o): return o.place).filter(func(o): return o != Vector2.INF), monde.zone(p.pos), type == "cultiver")
	if q == Vector2.INF:   # complet : le même travail, à côté
		_autre_batiment(p, b)
		return
	p.ordre.pos = b.pos
	p.place = q
	p.etat = "vers"
	if p.pos.distance_to(q) > 0.15 and not _marcher_vers(p, q):
		_dire("impossible", {"p": p})
		_repos(p)


func _autre_batiment(p: Personne, sauf: Dictionary) -> void:
	var type: String = p.ordre.type
	var mieux := {}
	for b in village.batiments.values():
		if b.n == sauf.n or b.pos.distance_to(sauf.pos) > CHERCHE:
			continue
		var bon: bool = not b.fini if type == "batir" else b.fini and b.type == MODES[type] and _attaches(b, type, p).size() < _places_max(type)
		if bon and (mieux.is_empty() or b.pos.distance_to(p.pos) < mieux.pos.distance_to(p.pos)):
			mieux = b
	if mieux.is_empty():
		_dire("complet", {"p": p, "b": sauf})
		_suivant(p)
		return
	p.ordre = p.ordre.duplicate()
	p.ordre.b = mieux.n
	p.ordre.erase("la")
	_approcher_batiment(p, mieux)


## Un chantier commence ici : qui s'y trouve en sort, et les chemins le contournent.
func degager(c: Vector2, r: float) -> void:
	for p in gens:
		if p.etat in ["repos", "travail"] and p.pos.distance_to(c) < r + 0.3:
			var d := (p.pos - c).normalized() if p.pos.distance_to(c) > 0.1 else Vector2.DOWN
			if p.etat == "repos":
				aller([p], c + d * (r + 1.5))
			else:
				_commencer(p, p.ordre)
		elif not p.chemin.is_empty() and p.pas < p.chemin.size():
			_marcher_vers(p, p.chemin[-1])


func _marcher_vers(p: Personne, q: Vector2) -> bool:
	p.chemin = monde.chemin(p.pos, q)
	p.pas = 0
	return not p.chemin.is_empty()


## Places prises autour d'une ressource, sans compter p.
func _pris(g: Dictionary, p: Personne) -> Array:
	var out := []
	for o in gens:
		if o != p and o.place != Vector2.INF and int(o.ordre.get("g", 0)) == g.n:
			out.append(o.place)
	return out


## Va se placer devant la ressource ; si elle est entourée, prend la voisine.
func _approcher(p: Personne, g: Dictionary) -> void:
	var q := monde.place(g, p.pos, _pris(g, p), monde.zone(p.pos))
	if q == Vector2.INF:
		_chercher(p, g.pos, g.n)
		return
	p.ordre.g = g.n
	p.ordre.pos = g.pos
	p.place = q
	p.etat = "vers"
	if p.pos.distance_to(q) > 0.15 and not _marcher_vers(p, q):
		_dire("impossible", {"p": p})
		_repos(p)


## Même ressource, la plus proche. Rien à portée : elle rapporte ce qu'elle a, puis attend.
func _chercher(p: Personne, autour := Vector2.INF, sauf := 0) -> void:
	var genre := p.genre()
	var c: Vector2 = autour if autour != Vector2.INF else p.ordre.get("pos", p.pos)
	var liste := []
	for g in monde.pres(c, CHERCHE):
		if g.genre == genre and g.n != sauf:
			liste.append([g.pos.distance_to(c) + g.pos.distance_to(p.pos) * 0.3, g])
	liste.sort_custom(func(a, b): return a[0] < b[0])
	var z := monde.zone(p.pos)
	for e in liste.slice(0, 24):
		var q := monde.place(e[1], p.pos, _pris(e[1], p), z)
		if q != Vector2.INF:
			p.ordre = {"type": "recolter", "g": e[1].n, "genre": genre, "espece": p.ordre.get("espece", ""), "pos": e[1].pos}
			_approcher(p, e[1])
			return
	if genre == "viande":   # plus de viande au sol : la bête suivante
		var proie := {}
		var dmin := CHERCHE
		var espece := "chevre" if p.ordre.get("espece", "") == "chevre" else "cerf"   # les chèvres : sur ordre seulement
		for a in monde.animaux:
			if a.espece == espece and Monde.sauvage(a) and a.pos.distance_to(c) < dmin:
				dmin = a.pos.distance_to(c)
				proie = a
		if not proie.is_empty():
			_commencer(p, {"type": "chasser", "a": proie.n, "genre": "viande", "espece": espece, "pos": proie.pos})
			return
	if p.charge > 0:
		p.ordre = {"type": "deposer", "genre": genre, "fini": true}
		_rentrer(p)
		return
	_dire("epuise", {"p": p, "genre": genre})
	_suivant(p)


func _rentrer(p: Personne) -> void:
	p.place = Vector2.INF
	p.etat = "retour"
	var voulu: int = p.bat() if p.ordre.type == "deposer" else -1
	if not _marcher_vers(p, village.depot(p.pos, p.porte, voulu)[1]):
		_dire("impossible", {"p": p})
		_repos(p)


# --- Le temps passe ----------------------------------------------------------------------

func avancer(dt: float) -> void:
	var chantiers := {}                # bâtiment → personnes qui y travaillent
	for p in gens:
		var avant := p.pos
		match p.etat:
			"repos":
				if not p.file.is_empty():
					_suivant(p)
			"marche":
				if _marcher(p, dt):
					_suivant(p)
			"vers":
				if _marcher(p, dt):
					_au_travail(p)
			"travail":
				_travailler(p, dt)
			"retour":
				if _marcher(p, dt):
					_vider(p)
			"chasse":
				_poursuivre(p, dt)
			"capture":
				_capturer(p, dt)
			"mene":
				_conduire(p, dt)
		if p.etat == "travail" and p.ordre.type == "batir":
			chantiers[p.bat()] = int(chantiers.get(p.bat(), 0)) + 1
		p.vitesse = avant.distance_to(p.pos) / dt if dt > 0.0 else 0.0
	for n in chantiers:
		if village.batiments.has(n):
			village.batir(village.batiments[n], chantiers[n], dt)
	_ecarter(dt)
	for l in lances.duplicate():
		l.t += dt
		if l.t >= VOL_S:
			lances.erase(l)
			var a := monde.animal(l.animal)
			if not a.is_empty() and not a.mort and monde.toucher(a, l.de):
				_dire("abattu", {"animal": a})


## Avance sur le chemin ; vrai à l'arrivée.
func _marcher(p: Personne, dt: float) -> bool:
	var reste := VITESSE * dt
	while p.pas < p.chemin.size():
		var d := p.chemin[p.pas] - p.pos
		var l := d.length()
		if l > 0.02:
			p.cap = lerp_angle(p.cap, atan2(d.x, d.y), 1.0 - exp(-11.0 * dt))
		if l > reste:
			p.pos += d / l * reste
			return false
		p.pos = p.chemin[p.pas]
		reste -= l
		p.pas += 1
	return true


func _au_travail(p: Personne) -> void:
	if p.ordre.type in ["batir", "cultiver", "elever"]:
		p.etat = "travail"
		p.temps = 0.0
		p.refaire = 7.0
		if p.ordre.type != "batir":
			p.ordre["la"] = true
			_changer_de_charge(p)
		return
	if not monde.gisements.has(p.ordre.g):
		_chercher(p)
		return
	p.etat = "travail"
	p.temps = 0.0
	_changer_de_charge(p)


## Changer de ressource fait perdre ce qu'on portait, comme dans Age of Empires.
func _changer_de_charge(p: Personne) -> void:
	if p.charge > 0 and Monde.GENRES[p.porte].res != Monde.GENRES[p.genre()].res:
		p.charge = 0
	p.porte = p.genre()


func _travailler(p: Personne, dt: float) -> void:
	if p.ordre.type != "recolter":
		_travailler_au_batiment(p, dt)
		return
	var g: Dictionary = monde.gisements.get(p.ordre.g, {})
	if g.is_empty():
		_chercher(p)
		return
	_regarder(p, g.pos, dt)
	p.temps += dt * village.cadence(g.genre)
	var capacite := village.capacite(g.genre)
	while p.temps >= 1.0 and p.charge < capacite:
		p.temps -= 1.0
		p.charge += 1
		var fini := monde.prendre(g)
		_dire("pris", {"g": g, "p": p})
		if fini:
			monde.epuiser(g)
			_dire("fini", {"g": g})
			break
	if p.charge >= capacite:
		_rentrer(p)
	elif g.reste <= 0:
		_chercher(p)


func _travailler_au_batiment(p: Personne, dt: float) -> void:
	var b: Dictionary = village.batiments.get(p.bat(), {})
	if b.is_empty():
		_suivant(p)
		return
	if p.ordre.type == "batir":
		_regarder(p, b.pos, dt)
		if b.fini:
			_apres_le_chantier(p, b)
		return
	var champ: bool = b.type == "parcelles"
	if not champ:
		_regarder(p, b.pos, dt)
	elif b.phase == "preparer":
		village.preparer(b, dt)
	elif b.phase == "pousse":
		if p.charge > 0:
			_rentrer(p)
		return
	p.temps = minf(p.temps + dt * village.cadence(p.genre()), 1.5)
	var capacite := village.capacite(p.genre())
	if p.temps >= 1.0 and p.charge < capacite and village.prendre(b):
		p.temps -= 1.0
		p.charge += 1
	if p.charge >= capacite:
		_rentrer(p)
		return
	p.refaire -= dt
	if champ and p.refaire <= 0.0:   # on avance dans le champ
		_approcher_batiment(p, b)


## Le chantier est fini : un autre tout près, sinon le travail qui va avec, comme dans Age of Empires.
func _apres_le_chantier(p: Personne, b: Dictionary) -> void:
	if not p.file.is_empty():
		_suivant(p)
		return
	var mieux := {}
	for o in village.batiments.values():
		if not o.fini and o.pos.distance_to(p.pos) < CHERCHE and (mieux.is_empty() or o.pos.distance_to(p.pos) < mieux.pos.distance_to(p.pos)):
			mieux = o
	if not mieux.is_empty():
		_au_batiment("batir", [p], mieux, false)
		return
	if b.type in ["parcelles", "ferme"]:
		employer([p], b)
		return
	var proche := {}
	for g in monde.pres(b.pos, 22.0):
		if g.genre in village.infos(b).depots and (proche.is_empty() or g.pos.distance_to(b.pos) < proche.pos.distance_to(b.pos)):
			proche = g
	if proche.is_empty():
		_repos(p)
	else:
		recolter([p], proche)


func _regarder(p: Personne, q: Vector2, dt: float) -> void:
	var d := q - p.pos
	p.cap = lerp_angle(p.cap, atan2(d.x, d.y), 1.0 - exp(-9.0 * dt))


func _vider(p: Personne) -> void:
	if p.charge > 0:
		var res: String = Monde.GENRES[p.porte].res
		var apres: int = stock[res] + p.charge
		if res == Monde.RES_NOURRITURE and apres > village.plafond():   # la réserve est pleine
			apres = maxi(stock[res], village.plafond())
			_dire("plein", {"p": p})
		var garde: int = apres - int(stock[res])
		stock[res] = apres
		_dire("depot", {"p": p, "res": res, "combien": p.charge, "garde": garde})
	p.charge = 0
	if p.ordre.has("reprendre") and p.file.is_empty():
		_commencer(p, p.ordre.reprendre)
	elif p.ordre.type in MODES and p.file.is_empty():
		_commencer(p, p.ordre)
	else:
		if p.ordre.get("fini", false):
			_dire("epuise", {"p": p, "genre": p.genre()})
		_suivant(p)


func _poursuivre(p: Personne, dt: float) -> void:
	var a := monde.animal(int(p.ordre.a))
	if a.is_empty() or a.mort:
		_apres_la_chasse(p, a)
		return
	if not Monde.sauvage(a):   # capturée entre-temps
		_chercher(p, a.pos)
		return
	p.ordre.pos = a.pos
	var d := p.pos.distance_to(a.pos)
	var portee := village.portee()
	if d <= portee and (a.vitesse < 2.0 or d < portee * 0.6):
		p.chemin.clear()
		_regarder(p, a.pos, dt)
		p.temps += dt
		if p.temps >= village.tir_s():
			p.temps -= village.tir_s()
			lances.append({"de": p.pos, "animal": a.n, "t": 0.0})
			_dire("jet", {"p": p, "animal": a})
		return
	p.temps = 0.0
	p.refaire -= dt
	if p.refaire <= 0.0 or p.pas >= p.chemin.size():
		p.refaire = 0.7
		if not _marcher_vers(p, a.pos):
			_dire("impossible", {"p": p})
			_suivant(p)
			return
	_marcher(p, dt)


func _apres_la_chasse(p: Personne, a: Dictionary) -> void:
	if a.is_empty():
		_suivant(p)
		return
	p.ordre = {"type": "recolter", "g": a.gisement, "genre": "viande", "espece": a.espece, "pos": a.pos}
	if monde.gisements.has(a.gisement):
		_approcher(p, monde.gisements[a.gisement])
	else:
		_chercher(p)


# --- Capture vivante ---------------------------------------------------------------------

## Un enclos a-t-il de la place ? Sinon elle s'arrête et le dit.
func _peut_mener(p: Personne) -> bool:
	if not village.sait("B2") or village.enclos_libre(p.pos).is_empty():
		_dire("sans_enclos", {"p": p})
		_suivant(p)
		return false
	return true


func _capturer(p: Personne, dt: float) -> void:
	var a := monde.animal(int(p.ordre.a))
	if a.is_empty() or not Monde.sauvage(a):
		_bete_suivante(p)
		return
	p.ordre.pos = a.pos
	var d := p.pos.distance_to(a.pos)
	if d <= Village.Age.LASSO and a.vitesse < 2.0:
		p.chemin.clear()
		_regarder(p, a.pos, dt)
		p.temps += dt
		if p.temps < Village.Age.CAPTURE_S:
			return
		p.temps = 0.0
		if not _peut_mener(p):
			return
		if a.piege > 0 or monde.alea.randf() < village.chance_capture():
			a.mene = p.n
			a.vitesse = 0.0
			_retirer_le_piege(a)
			p.ordre = {"type": "mener", "a": a.n, "pos": a.pos, "depuis": a.pos, "b": -1}
			_dire("capture", {"p": p, "animal": a})
			_mener(p)
		else:
			_dire("echappe", {"p": p, "animal": a})
			monde.effrayer(a, p.pos)
		return
	p.temps = 0.0
	p.refaire -= dt
	if p.refaire <= 0.0 or p.pas >= p.chemin.size():
		p.refaire = 0.7
		if not _marcher_vers(p, a.pos):
			_dire("impossible", {"p": p})
			_suivant(p)
			return
	_marcher(p, dt)


## Un piège sert une fois.
func _retirer_le_piege(a: Dictionary) -> void:
	var b: Dictionary = village.batiments.get(a.piege, {})
	a.piege = 0
	if not b.is_empty():
		village.retirer(b)


func _mener(p: Personne) -> void:
	var a := monde.animal(int(p.ordre.a))
	var e: Dictionary = village.batiments.get(p.bat(), {})
	if e.is_empty() or not e.fini:
		e = village.enclos_libre(p.pos)
	if a.is_empty() or a.mort or e.is_empty():
		_dire("sans_enclos", {"p": p})
		_lacher(p)
		_suivant(p)
		return
	a.mene = p.n
	p.ordre.b = e.n
	p.ordre.pos = e.pos
	p.etat = "mene"
	if not _marcher_vers(p, monde.autour(e.pos, village.rayon_depot(e), p.pos)):
		_dire("impossible", {"p": p})
		_lacher(p)
		_suivant(p)


## Elle marche devant, la bête suit au bout de la corde.
func _conduire(p: Personne, dt: float) -> void:
	var a := monde.animal(int(p.ordre.a))
	var e: Dictionary = village.batiments.get(p.bat(), {})
	if e.is_empty():
		_mener(p)
		return
	var fini := _marcher(p, dt)
	var d := p.pos - Vector2(a.pos)
	var avant: Vector2 = a.pos
	if d.length() > 1.7:
		a.pos += d.normalized() * minf(d.length() - 1.7, VITESSE * 1.6 * dt)
		a.cap = lerp_angle(a.cap, atan2(d.x, d.y), 1.0 - exp(-6.0 * dt))
	a.vitesse = avant.distance_to(a.pos) / dt if dt > 0.0 else 0.0
	if fini:
		village.entrer(a, e)
		_bete_suivante(p)


## La bête que menait p est lâchée : elle reste où elle est, en liberté.
func _lacher(p: Personne) -> void:
	if p.ordre.get("type", "") != "mener":
		return
	var a := monde.animal(int(p.ordre.a))
	if not a.is_empty() and a.mene == p.n:
		a.mene = 0
		a.vitesse = 0.0
		a.foyer = a.pos
		a.but = a.pos


func _bete_suivante(p: Personne) -> void:
	if not p.file.is_empty():
		_suivant(p)
		return
	var prises := gens.filter(func(q): return q != p and q.ordre.get("type", "") == "capturer").map(func(q): return q.ordre.a)
	var c: Vector2 = p.ordre.get("depuis", p.ordre.pos)   # là où était le troupeau
	var mieux := {}
	for a in monde.animaux:
		if a.espece == "chevre" and Monde.sauvage(a) and not a.n in prises and minf(a.pos.distance_to(p.pos), a.pos.distance_to(c)) < CHERCHE * 1.6:
			if mieux.is_empty() or a.pos.distance_to(p.pos) < mieux.pos.distance_to(p.pos):
				mieux = a
	if mieux.is_empty() or village.enclos_libre(p.pos).is_empty():
		_repos(p)
	else:
		_commencer(p, {"type": "capturer", "a": mieux.n, "pos": mieux.pos})


## Enclos vers lequel la personne n mène une bête ; −1 sinon.
func but_de(n: int) -> int:
	var p := personne(n)
	return p.bat() if p and p.ordre.get("type", "") == "mener" else -1


## Deux personnes ne restent pas l'une dans l'autre ; celles qui travaillent gardent leur place.
func _ecarter(dt: float) -> void:
	for i in gens.size():
		for j in range(i + 1, gens.size()):
			var a := gens[i]
			var b := gens[j]
			var d := b.pos - a.pos
			var l := d.length()
			if l >= 0.62:
				continue
			d = d / l if l > 0.01 else Vector2.from_angle(a.n * 2.1)
			for e in [[a, -1.0], [b, 1.0]]:
				var p: Personne = e[0]
				if p.etat == "travail":
					continue
				var q: Vector2 = p.pos + d * float(e[1]) * minf(0.9 * dt, 0.62 - l)
				if monde.libre(monde.maille(q)):
					p.pos = q


# --- Pour l'interface --------------------------------------------------------------------

func sans_ouvrage() -> Array:
	return gens.filter(func(p): return p.etat == "repos")


## Combien de personnes récoltent chaque ressource.
func a_la_tache() -> Dictionary:
	var out := {Monde.RES_NOURRITURE: 0, Monde.RES_BOIS: 0, Monde.RES_PIERRE: 0}
	for p in gens:
		if p.genre() != "" and p.etat != "repos":
			out[Monde.GENRES[p.genre()].res] += 1
	return out


## Ce que fait une personne, en clair.
func activite(p: Personne) -> String:
	match p.etat:
		"repos": return "Sans ouvrage"
		"marche": return "En marche"
		"chasse": return "Chasse la chèvre" if p.ordre.get("espece", "") == "chevre" else "Chasse le cerf"
		"capture": return "Capture une chèvre"
		"mene": return "Mène une chèvre à l'enclos"
		"retour": return "Rapporte sa charge" if p.charge > 0 else "Rentre au " + village.lieu()
	if p.bat() >= 0 and p.ordre.type != "deposer":
		var b: Dictionary = village.batiments.get(p.bat(), {})
		match p.ordre.type:
			"batir": return ("Bâtit : %s" if p.etat == "travail" else "Va bâtir : %s") % str(village.infos(b).nom).to_lower() if not b.is_empty() else ""
			"elever": return "Soigne les bêtes" if p.etat == "travail" else "Va à la ferme"
			"cultiver":
				if p.etat != "travail" or b.is_empty():
					return "Va au champ"
				return {"preparer": "Prépare le champ", "pousse": "Attend la récolte", "mure": "Récolte le grain"}[b.phase]
	return {"arbre": "Coupe du bois", "baies": "Cueille des baies", "pierre": "Ramasse de la pierre", "poisson": "Pêche",
		"viande": "Prend la viande"}.get(p.genre(), "") if p.etat == "travail" else {"arbre": "Va couper du bois", "baies": "Va cueillir des baies",
		"pierre": "Va ramasser de la pierre", "poisson": "Va pêcher", "viande": "Va chercher la viande"}.get(p.genre(), "")


# --- Sauvegarde --------------------------------------------------------------------------

static func _ecrire_ordre(o: Dictionary) -> Dictionary:
	var d := o.duplicate(true)
	for k in ["pos", "depuis"]:
		if d.has(k):
			d[k] = [d[k].x, d[k].y]
	if d.has("reprendre"):
		d.reprendre = _ecrire_ordre(d.reprendre)
	return d


## Relu du fichier : les nombres entiers y sont devenus des décimaux.
static func _lire_ordre(d: Dictionary) -> Dictionary:
	var o := d.duplicate(true)
	for k in ["g", "a", "b"]:
		if o.has(k):
			o[k] = int(o[k])
	for k in ["pos", "depuis"]:
		if o.has(k):
			o[k] = Vector2(o[k][0], o[k][1])
	if o.has("reprendre"):
		o.reprendre = _lire_ordre(o.reprendre)
	return o


func ecrire() -> Dictionary:
	var liste := []
	for p in gens:
		liste.append({"n": p.n, "nom": p.nom, "femme": p.femme, "ancetre": p.ancetre, "pos": [p.pos.x, p.pos.y], "cap": p.cap, "charge": p.charge, "porte": p.porte, "vie": p.vie,
			"ordre": _ecrire_ordre(p.ordre) if not p.ordre.is_empty() else {}, "file": p.file.map(_ecrire_ordre)})
	return {"gens": liste, "stock": stock.duplicate()}


func lire(d: Dictionary) -> void:
	gens.clear()
	for e in d.gens:
		var p := Personne.new()
		p.n = int(e.n)
		p.nom = str(e.nom)
		p.femme = bool(e.femme)
		p.ancetre = str(e.get("ancetre", ""))
		p.pos = Vector2(e.pos[0], e.pos[1])
		p.cap = float(e.cap)
		p.charge = int(e.charge)
		p.porte = str(e.porte)
		p.vie = int(e.vie)
		p.file.assign((e.file as Array).map(_lire_ordre))
		gens.append(p)
		if not (e.ordre as Dictionary).is_empty():
			var o := _lire_ordre(e.ordre)
			# Sac plein : elle rentrait. Le travail reprendra après le dépôt.
			if o.type in MODES and p.charge > 0 and p.charge >= village.capacite(p.porte):
				p.ordre = o
				_rentrer(p)
			else:
				_commencer(p, o)
	for k in stock:
		stock[k] = int(d.stock.get(k, 0))
