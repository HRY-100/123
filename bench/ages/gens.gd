extends RefCounted
## Les 8 personnes du camp (Âge I) et leurs ordres, comme dans Age of Empires : elles vont où on
## leur dit, récoltent, rapportent à la grande tente et y retournent d'elles-mêmes. Sans affichage.

const Monde := preload("res://bench/ages/monde.gd")

const VITESSE := 3.0          # m/s [PI] : 20 par minute quand la ressource est à 30 m (règle de l'arbre)
const CADENCE := 1.0          # unités récoltées par seconde
const CAPACITE := 10          # ce qu'une personne porte
const PORTEE := 10.0          # jet de lance (m) [PI]
const JET_S := 1.7            # une lance toutes les… [PI]
const VOL_S := 0.45           # vol de la lance
const CHERCHE := 45.0         # ressource épuisée : on cherche la même à moins de… (m) [PI]
const VIE := 25               # points de vie [PI] : rien ne blesse encore
const NOMS := [["Aro", false], ["Buna", true], ["Dagan", false], ["Ilma", true], ["Koro", false], ["Neya", true], ["Taum", false], ["Wena", true]]   # [PI]


class Personne extends RefCounted:
	var n := 0
	var nom := ""
	var femme := false
	var pos := Vector2.ZERO
	var cap := 0.0                      # vers où elle regarde (0 = +Z)
	var etat := "repos"                 # repos, marche, vers, travail, retour, chasse
	var ordre := {}                     # ordre en cours
	var file: Array = []                # ordres suivants (Maj + clic droit)
	var chemin := PackedVector2Array()
	var pas := 0
	var place := Vector2.INF            # endroit où elle travaille
	var charge := 0
	var porte := ""                     # genre de ce qu'elle porte
	var temps := 0.0                    # temps du geste en cours
	var refaire := 0.0                  # chasse : prochain calcul du chemin
	var vie := VIE
	var vitesse := 0.0                  # vitesse réelle, pour l'animation

	func genre() -> String:             # ce qu'elle récolte
		return str(ordre.get("genre", ""))


var monde: Monde
var gens: Array[Personne] = []
var stock := {Monde.RES_NOURRITURE: 0, Monde.RES_BOIS: 0, Monde.RES_PIERRE: 0}
var lances: Array[Dictionary] = []     # en l'air : {de, animal, t}
var sur := Callable()                  # (événement, données) : affichage et interface


func creer() -> void:
	for k in NOMS.size():
		var p := Personne.new()
		p.n = k + 1
		p.nom = NOMS[k][0]
		p.femme = NOMS[k][1]
		var a := PI * 0.5 + (k - 3.5) * 0.42      # en arc devant la tente, autour du feu
		p.pos = monde.site + Monde.FEU + Vector2(cos(a), sin(a)) * 3.4
		p.cap = atan2(-cos(a), -sin(a))
		gens.append(p)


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


func recolter(qui: Array, g: Dictionary, ajouter := false) -> void:
	for p: Personne in qui:
		ordonner(p, {"type": "recolter", "g": g.n, "genre": g.genre, "pos": g.pos}, ajouter)


func chasser(qui: Array, a: Dictionary, ajouter := false) -> void:
	for p: Personne in qui:
		ordonner(p, {"type": "chasser", "a": a.n, "genre": "viande", "pos": a.pos}, ajouter)


func deposer(qui: Array, ajouter := false) -> void:
	for p: Personne in qui:
		var o := {"type": "deposer", "pos": monde.depot(p.pos)}
		if p.ordre.has("genre") and p.charge > 0:   # après le dépôt, elle reprend son travail
			o["reprendre"] = p.ordre.duplicate()
			o["genre"] = p.genre()
		ordonner(p, o, ajouter)


func arreter(qui: Array) -> void:
	for p: Personne in qui:
		p.file.clear()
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
			p.ordre = {"type": "recolter", "g": e[1].n, "genre": genre, "pos": e[1].pos}
			_approcher(p, e[1])
			return
	if genre == "viande":   # plus de viande au sol : la bête suivante
		var proie := {}
		var dmin := CHERCHE
		for a in monde.animaux:
			if not a.mort and a.pos.distance_to(c) < dmin:
				dmin = a.pos.distance_to(c)
				proie = a
		if not proie.is_empty():
			_commencer(p, {"type": "chasser", "a": proie.n, "genre": "viande", "pos": proie.pos})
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
	if not _marcher_vers(p, monde.depot(p.pos)):
		_dire("impossible", {"p": p})
		_repos(p)


# --- Le temps passe ----------------------------------------------------------------------

func avancer(dt: float) -> void:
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
		p.vitesse = avant.distance_to(p.pos) / dt if dt > 0.0 else 0.0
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
	if not monde.gisements.has(p.ordre.g):
		_chercher(p)
		return
	p.etat = "travail"
	p.temps = 0.0
	# Changer de ressource fait perdre ce qu'on portait, comme dans Age of Empires.
	if p.charge > 0 and Monde.GENRES[p.porte].res != Monde.GENRES[p.genre()].res:
		p.charge = 0
	p.porte = p.genre()


func _travailler(p: Personne, dt: float) -> void:
	var g: Dictionary = monde.gisements.get(p.ordre.g, {})
	if g.is_empty():
		_chercher(p)
		return
	_regarder(p, g.pos, dt)
	p.temps += dt * CADENCE
	while p.temps >= 1.0 and p.charge < CAPACITE:
		p.temps -= 1.0
		p.charge += 1
		var fini := monde.prendre(g)
		_dire("pris", {"g": g, "p": p})
		if fini:
			monde.epuiser(g)
			_dire("fini", {"g": g})
			break
	if p.charge >= CAPACITE:
		_rentrer(p)
	elif g.reste <= 0:
		_chercher(p)


func _regarder(p: Personne, q: Vector2, dt: float) -> void:
	var d := q - p.pos
	p.cap = lerp_angle(p.cap, atan2(d.x, d.y), 1.0 - exp(-9.0 * dt))


func _vider(p: Personne) -> void:
	if p.charge > 0:
		stock[Monde.GENRES[p.porte].res] += p.charge
		_dire("depot", {"p": p, "res": Monde.GENRES[p.porte].res, "combien": p.charge})
	p.charge = 0
	if p.ordre.has("reprendre") and p.file.is_empty():
		_commencer(p, p.ordre.reprendre)
	elif p.ordre.type == "recolter" and p.file.is_empty():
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
	p.ordre.pos = a.pos
	var d := p.pos.distance_to(a.pos)
	if d <= PORTEE and (a.vitesse < 2.0 or d < PORTEE * 0.6):
		p.chemin.clear()
		_regarder(p, a.pos, dt)
		p.temps += dt
		if p.temps >= JET_S:
			p.temps -= JET_S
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
	p.ordre = {"type": "recolter", "g": a.gisement, "genre": "viande", "pos": a.pos}
	if monde.gisements.has(a.gisement):
		_approcher(p, monde.gisements[a.gisement])
	else:
		_chercher(p)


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
		"chasse": return "Chasse le cerf"
		"retour": return "Rapporte à la tente" if p.charge > 0 else "Rentre à la tente"
	return {"arbre": "Coupe du bois", "baies": "Cueille des baies", "pierre": "Ramasse de la pierre", "poisson": "Pêche",
		"viande": "Prend la viande"}.get(p.genre(), "") if p.etat == "travail" else {"arbre": "Va couper du bois", "baies": "Va cueillir des baies",
		"pierre": "Va ramasser de la pierre", "poisson": "Va pêcher", "viande": "Va chercher la viande"}.get(p.genre(), "")


# --- Sauvegarde --------------------------------------------------------------------------

static func _ecrire_ordre(o: Dictionary) -> Dictionary:
	var d := o.duplicate(true)
	if d.has("pos"):
		d.pos = [d.pos.x, d.pos.y]
	if d.has("reprendre"):
		d.reprendre = _ecrire_ordre(d.reprendre)
	return d


## Relu du fichier : les nombres entiers y sont devenus des décimaux.
static func _lire_ordre(d: Dictionary) -> Dictionary:
	var o := d.duplicate(true)
	for k in ["g", "a"]:
		if o.has(k):
			o[k] = int(o[k])
	if o.has("pos"):
		o.pos = Vector2(o.pos[0], o.pos[1])
	if o.has("reprendre"):
		o.reprendre = _lire_ordre(o.reprendre)
	return o


func ecrire() -> Dictionary:
	var liste := []
	for p in gens:
		liste.append({"n": p.n, "nom": p.nom, "femme": p.femme, "pos": [p.pos.x, p.pos.y], "cap": p.cap, "charge": p.charge, "porte": p.porte, "vie": p.vie,
			"ordre": _ecrire_ordre(p.ordre) if not p.ordre.is_empty() else {}, "file": p.file.map(_ecrire_ordre)})
	return {"gens": liste, "stock": stock.duplicate()}


func lire(d: Dictionary) -> void:
	gens.clear()
	for e in d.gens:
		var p := Personne.new()
		p.n = int(e.n)
		p.nom = str(e.nom)
		p.femme = bool(e.femme)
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
			if o.type == "recolter" and p.charge >= CAPACITE:
				p.ordre = o
				_rentrer(p)
			else:
				_commencer(p, o)
	for k in stock:
		stock[k] = int(d.stock.get(k, 0))
