extends RefCounted
## Les équipes de la ville, dès l'Âge VI : les pompiers, la police, les ambulances et les éboueurs, partis de leur
## bâtiment, et les derniers travailleurs que l'on dirige, devenus ouvriers des travaux publics. Elles font leur service
## seules ; dès qu'on leur donne un ordre, elles obéissent, puis le reprennent. Ici aussi : ce qui arrive en ville
## (incendies, cambriolages, malaises) et les ordures. Sans affichage. Les textes et les nombres sont dans age6.gd ; les
## pas, dans gens.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const GESTES := ["secourir", "patrouiller", "tournee", "rentrer"]   # ce qu'elles font, en plus d'aller quelque part
const PAUSE := 0.5                     # s, comme dans zones.gd
const GUET_S := 3.0                    # un agent en patrouille s'arrête à chaque coin de rue
const PARTOUT := 100000.0              # m : une tournée sans quartier
const VIDER := 3.0                     # s pour descendre un malade à l'hôpital
const MOITIE := 0.25                   # part d'une journée d'ordures à partir de laquelle une tournée s'arrête à une porte

var village                            # village.gd
var alea := RandomNumberGenerator.new()   # à elles : ce qui arrive en ville ne change rien au reste
var incidents: Array[Dictionary] = []  # {n, genre, b : le bâtiment, pos : sa porte, t : s depuis le début, feu : sa force}
var bilans := {}                       # genre → [réglés, manqués]
var depuis := 0.0                      # s passées à l'Âge VI
var tirage := {}                       # genre → où en est le prochain : il arrive à 1 ; vide pendant le répit
var _releve := {}                      # bâtiment → s depuis qu'il y manque quelqu'un
var _numero := 1
var _t := 0.0


func _init() -> void:
	for genre in Age6.INCIDENTS:
		bilans[genre] = [0, 0]


func avancer(dt: float) -> void:
	_t += dt
	if _t < PAUSE:
		return
	var t := _t
	_t = 0.0
	depuis += t
	_relever(t)
	_salir(t)
	for i in incidents.duplicate():
		_empirer(i, t)
	if depuis >= Age6.REPIT_J * Age.JOUR:
		_tirer_au_sort(t)
	_envoyer()
	_aux_chantiers()


# --- Qui en est ----------------------------------------------------------------------------------------------

func membres(k: String) -> Array:
	return village.gens.gens.filter(func(p): return p.equipe == k)


## Ceux qui partent de ce bâtiment.
func de(b: Dictionary) -> Array:
	return village.gens.gens.filter(func(p): return p.equipe != "" and p.depart == b.n)


## L'équipe qui part de ce type de bâtiment ; vide s'il n'y en a pas.
static func du(type: String) -> String:
	for k in Age6.EQUIPES:
		if Age6.EQUIPES[k].bat == type:
			return k
	return ""


## L'équipe qui règle cela.
static func pour(genre: String) -> String:
	for k in Age6.EQUIPES:
		if Age6.EQUIPES[k].pour == genre:
			return k
	return ""


## Ceux que l'on dirige encore un par un, sans arme : à l'Âge VI, les ouvriers des travaux publics.
static func ouvrier(p) -> bool:
	return p.arme == "" and p.equipe == "" and not p.renfort and p.habitant == 0


## « Pompier », « Ouvrière des travaux publics » ; vide pour les autres.
func titre(p) -> String:
	if p.equipe != "":
		return Age6.EQUIPES[p.equipe].qui[int(p.femme)]
	return Age6.TRAVAUX[int(p.femme)] if village.age >= 6 and ouvrier(p) else ""


## Leur bâtiment ; vide s'il ne sert plus.
func base(p) -> Dictionary:
	var b: Dictionary = village.batiments.get(p.depart, {})
	return b if not b.is_empty() and village.en_service(b) else {}


## Où il attend : là où le joueur l'a placé, sinon devant son bâtiment.
func poste(p) -> Vector2:
	if p.garde != Vector2.INF:
		return p.garde
	var b := base(p)
	if b.is_empty():
		return Vector2.INF
	var rang := maxi(0, de(b).find(p))
	var cote := Vector2(cos(b.tour), -sin(b.tour))
	return village.devant(b, 2.0) + cote * (rang - (int(Age6.EQUIPES[p.equipe].nb) - 1) * 0.5) * (1.3 if Age6.EQUIPES[p.equipe].voiture == "" else 5.0)


func allure(p) -> float:
	return Age6.EQUIPES[p.equipe].allure


## Chaque bâtiment en service a son équipe au complet ; celle d'un bâtiment démoli s'en va.
func _relever(t: float) -> void:
	for p in village.gens.gens.duplicate():
		if p.equipe != "" and not village.batiments.has(p.depart):
			village.gens.quitter(p)
	for k in Age6.EQUIPES:
		for b in village.actifs(Age6.EQUIPES[k].bat):
			if de(b).size() >= int(Age6.EQUIPES[k].nb):
				_releve.erase(b.n)
				continue
			_releve[b.n] = float(_releve.get(b.n, 0.0)) + t
			if _releve[b.n] >= Age6.RELEVE_S:
				_releve.erase(b.n)
				var premier := de(b).is_empty()
				while de(b).size() < int(Age6.EQUIPES[k].nb):
					var p = village.gens.naitre(village.zones.porte(b))
					p.equipe = k
					p.depart = b.n
				if premier:
					village._dire("equipe", {"k": k, "b": b})


# --- Ce qui arrive en ville -------------------------------------------------------------------------------------

func incident(n: int) -> Dictionary:
	for i in incidents:
		if i.n == n:
			return i
	return {}


## Ce qui se passe dans ce bâtiment ; vide si tout va bien.
func chez(b: Dictionary) -> Dictionary:
	for i in incidents:
		if i.b == b.n:
			return i
	return {}


## Qui s'en occupe en ce moment.
func y_vont(i: Dictionary) -> Array:
	return village.gens.gens.filter(func(p): return p.equipe != "" and ([p.ordre] + p.file).any(func(o): return o.get("type", "") == "secourir" and int(o.i) == i.n))


## Bâtiments habités par quelqu'un.
func _habites() -> Array:
	return village.batiments.values().filter(func(b): return Age3.LOGIS.has(b.type) and b.fini and b.habitant > 0)


## Bâtiments où cela peut arriver maintenant.
func ou(genre: String) -> Array:
	var libre := func(b) -> bool: return village.en_service(b) and chez(b).is_empty()
	match genre:
		"incendie":
			return village.batiments.values().filter(func(b): return b.type in Age6.BRULENT and libre.call(b) and (not Age3.LOGIS.has(b.type) or b.habitant > 0))
		"vol":
			var agents := membres("police").filter(func(p): return p.etat != "marche" or p.ordre.get("type", "") == "patrouiller")
			var garde := func(b) -> bool: return agents.any(func(p): return p.pos.distance_to(b.pos) < Age6.PATROUILLE)
			return village.batiments.values().filter(func(b): return b.type in Age6.VOLES and libre.call(b) and (not Age3.LOGIS.has(b.type) or b.habitant > 0) and not garde.call(b))
	return _habites().filter(func(b): return libre.call(b) and b.membres >= 2.0)


## Combien il en arrive par jour, dans la ville comme elle est.
func par_jour(genre: String) -> float:
	var x: Dictionary = Age6.INCIDENTS[genre]
	return minf(float(x.max), _habites().size() / float(x.pour))


func _tirer_au_sort(t: float) -> void:
	for genre in Age6.INCIDENTS:
		if not tirage.has(genre):
			tirage[genre] = alea.randf_range(-0.4, 0.4)   # les premiers non plus n'arrivent pas tous ensemble
		tirage[genre] += par_jour(genre) * t / Age.JOUR
		if tirage[genre] >= 1.0:
			tirage[genre] = alea.randf_range(-0.4, 0.4)   # jamais à heure fixe
			var l := ou(genre)
			if not l.is_empty():
				arriver(genre, l[alea.randi() % l.size()])


## Cela commence ici.
func arriver(genre: String, b: Dictionary) -> Dictionary:
	var i := {"n": _numero, "genre": genre, "b": b.n, "pos": village.zones.porte(b), "t": 0.0, "feu": Age6.FEU}
	_numero += 1
	incidents.append(i)
	village._dire("incident", {"i": i, "b": b, "k": pour(genre), "vient": not village.actifs(Age6.EQUIPES[pour(genre)].bat).is_empty()})
	return i


## Secondes qui restent pour le régler.
func reste(i: Dictionary) -> float:
	var s: float = Age6.INCIDENTS[i.genre].s
	return maxf(0.0, (1.0 - i.feu) / (1.0 - Age6.FEU) * s if i.genre == "incendie" else s - i.t)


func _empirer(i: Dictionary, t: float) -> void:
	i.t += t
	if not village.batiments.has(i.b) or not village.batiments[i.b].fini:   # démoli entre-temps
		incidents.erase(i)
		return
	if i.genre == "incendie":
		i.feu += (1.0 - Age6.FEU) * t / float(Age6.INCIDENTS.incendie.s)
		if i.feu >= 1.0:
			_manquer(i)
	elif i.t >= float(Age6.INCIDENTS[i.genre].s) and not y_vont(i).any(func(p): return p.etat == "travail" and p.ordre.type == "secourir"):
		_manquer(i)


## Personne n'est venu à temps.
func _manquer(i: Dictionary) -> void:
	var b: Dictionary = village.batiments[i.b]
	incidents.erase(i)
	bilans[i.genre][1] += 1
	var d := {"i": i, "b": b, "or": 0}
	match i.genre:
		"incendie": _bruler(b)
		"vol":
			var caisse: int = village.gens.stock["or"]
			d["or"] = mini(caisse, clampi(int(caisse * Age6.VOL_PART), Age6.VOL_PIECES[0], Age6.VOL_PIECES[1]))
			village.gens.stock["or"] -= d["or"]
		"malaise":
			b.membres = maxf(1.0, b.membres - 1.0)
			village.zones._compter()
	village._dire("incident_manque", d)


## Il n'en reste que la moitié : c'est de nouveau un chantier, que ses habitants et les ouvriers finissent de rebâtir.
func _bruler(b: Dictionary) -> void:
	for k in range(b.file.size() - 1, -1, -1):
		village.annuler(b, k)
	b.fini = false
	b.fait = Age6.BRULE_RESTE
	b.paye = {}                        # le démolir alors ne rend rien
	b.abime = true
	village.zones.perimer()
	village._dire("brule", {"b": b})


func _regler(i: Dictionary, p) -> void:
	incidents.erase(i)
	bilans[i.genre][0] += 1
	village._dire("incident_regle", {"i": i, "b": village.batiments.get(i.b, {}), "p": p})


# --- Les ordures ----------------------------------------------------------------------------------------------------

func _salir(t: float) -> void:
	for b in _habites():
		b.ordures = minf(b.membres * Age6.SALE_J * 1.5, float(b.get("ordures", 0.0)) + b.membres * t / Age.JOUR)


## Jours d'ordures devant cette porte.
static func jours(b: Dictionary) -> float:
	return float(b.get("ordures", 0.0)) / maxf(1.0, b.get("membres", 0.0))


## La famille s'en plaint.
static func sale(b: Dictionary) -> bool:
	return jours(b) >= Age6.SALE_J


## Portes où cette tournée peut s'arrêter ; r : à moins de … de q.
func a_ramasser(q: Vector2, r: float, sauf = null) -> Array:
	var pris := {}
	for p in membres("eboueurs"):
		if p != sauf and p.ordre.get("type", "") == "tournee":
			pris[int(p.ordre.get("vers", 0))] = true
	return _habites().filter(func(b): return jours(b) >= MOITIE and not pris.has(b.n) and b.pos.distance_to(q) <= r)


# --- Le service, sans ordre -------------------------------------------------------------------------------------------

## Il peut partir : aucun ordre du joueur ne le retient.
static func libre(p) -> bool:
	return p.file.is_empty() and (p.etat == "repos" or p.ordre.get("seul", false) and p.ordre.type != "secourir") and p.bord == 0.0


## À chaque urgence, l'équipe libre la plus proche ; la plus ancienne d'abord.
func _envoyer() -> void:
	for i in incidents:
		var k := pour(i.genre)
		var manque: int = int(Age6.INCIDENTS[i.genre].nb) - y_vont(i).size()
		var l := membres(k).filter(func(p): return libre(p) and not base(p).is_empty())
		l.sort_custom(func(a, b): return a.pos.distance_squared_to(i.pos) < b.pos.distance_squared_to(i.pos))
		for p in l.slice(0, maxi(0, manque)):
			village.gens._commencer(p, {"type": "secourir", "i": i.n, "pos": i.pos, "seul": true})


## Il n'a plus rien à faire.
func suite(p) -> void:
	var b := base(p)
	if b.is_empty():
		return
	var place: bool = p.garde != Vector2.INF
	var tour := {"type": "tournee", "pos": p.garde if place else Vector2(b.pos), "r": Age6.QUARTIER if place else PARTOUT}
	if p.bord > 0.0 and p.equipe == "hopital":
		_seul(p, {"type": "rentrer", "pos": poste(p)})
	elif p.equipe == "eboueurs" and (p.bord > 0.0 or a_ramasser(tour.pos, tour.r, p).any(func(x): return jours(x) >= 1.0)):
		_seul(p, tour)
	elif p.ronde:
		_seul(p, {"type": "patrouiller", "pos": p.garde, "coins": 4})
	elif p.equipe == "police" and not place and de(b).find(p) % 2 == 0:   # un sur deux reste au commissariat
		var l := _habites()
		var q: Vector2 = l[alea.randi() % l.size()].pos if not l.is_empty() else Vector2(b.pos)
		_seul(p, {"type": "patrouiller", "pos": q, "coins": 4})
	elif p.pos.distance_to(poste(p)) > 2.0:
		_seul(p, {"type": "rentrer", "pos": poste(p)})


func _seul(p, o: Dictionary) -> void:
	village.gens._commencer(p, o.merged({"seul": true}))


## Les ouvriers des travaux publics vont d'eux-mêmes aux chantiers que l'on a posés et à ce qui a brûlé.
func _aux_chantiers() -> void:
	var l: Array = village.gens.gens.filter(func(p): return ouvrier(p) and p.etat == "repos" and p.file.is_empty() and p.oisif >= Age6.TRAVAUX_S and not p.chariot and p.bateau == 0)
	if l.is_empty():
		return
	var chantiers: Array = village.batiments.values().filter(func(b): return not b.fini and b.n > 0 and b.get("chez", 0) == 0 and (not Age3.LOGIS.has(b.type) or b.get("abime", false)))
	for p in l:
		var mieux := {}
		for b in chantiers:
			if (mieux.is_empty() or b.pos.distance_squared_to(p.pos) < mieux.pos.distance_squared_to(p.pos)) and village.gens._attaches(b, "batir").size() < Age6.TRAVAUX_NB \
				and village.place(b, p.pos, [], village.monde.zone(p.pos)) != Vector2.INF:
				mieux = b
		if not mieux.is_empty():
			_seul(p, village.gens.ordre_au("batir", mieux))
			p.oisif = 0.0


# --- Les gestes ----------------------------------------------------------------------------------------------------------

## Va là où son ordre l'appelle.
func partir(p) -> void:
	var o: Dictionary = p.ordre
	var monde = village.monde
	var z: int = monde.zone(p.pos)
	var but := Vector2.INF
	match o.type:
		"secourir":
			var i := incident(int(o.i))
			if not i.is_empty():
				var b: Dictionary = village.batiments.get(i.b, {})
				var rang := y_vont(i).find(p)
				but = village.zones.devanture(b, [0.0, 2.6, -2.6, 4.0][clampi(rang, 0, 3)]) if not b.is_empty() else but
		"rentrer":
			but = village.devant(base(p), 2.0) if p.bord > 0.0 and not base(p).is_empty() else poste(p)
		"patrouiller":
			but = _coin(o, z)
		"tournee":
			but = _porte_suivante(p, o)
	if but != Vector2.INF:
		but = monde.point_libre(but, z)
	p.place = but
	p.etat = "vers"
	p.temps = 0.0
	if but == Vector2.INF or (p.pos.distance_to(but) > 0.15 and not village.gens._marcher_vers(p, but)):
		if o.type == "secourir" and but != Vector2.INF:
			village._dire("impossible", {"p": p})
		village.gens._suivant(p)


## Un coin de rue du quartier ; aucun quand la ronde est finie.
func _coin(o: Dictionary, z: int) -> Vector2:
	if o.has("coins"):
		if int(o.coins) <= 0:
			return Vector2.INF
		o.coins = int(o.coins) - 1
	var monde = village.monde
	var l: Array = village.routes.mailles.keys().filter(func(c): return monde.centre(c).distance_to(o.pos) < Age6.QUARTIER and monde.zone(monde.centre(c)) == z)
	return monde.centre(l[alea.randi() % l.size()]) if not l.is_empty() else Vector2(o.pos)


## Au plus sale et au plus près ; tombereau plein, ou quartier fini, à la décharge.
func _porte_suivante(p, o: Dictionary) -> Vector2:
	o.vers = 0
	var l := a_ramasser(o.pos, float(o.get("r", PARTOUT)), p) if p.bord < Age6.TOMBEREAU else []
	if o.get("seul", false):
		l = l.filter(func(b): return jours(b) >= 1.0)
	if not l.is_empty():
		var note := func(b) -> float: return minf(jours(b), Age6.SALE_J) * 25.0 - p.pos.distance_to(b.pos)
		var mieux: Dictionary = l.reduce(func(a, b): return b if note.call(b) > note.call(a) else a)
		o.vers = mieux.n
		return village.zones.devanture(mieux, 1.5)
	var b := base(p)
	return village.devant(b, 2.0) if p.bord > 0.0 and not b.is_empty() else Vector2.INF


## Il y est.
func vivre(p, dt: float) -> void:
	var o: Dictionary = p.ordre
	p.temps += dt
	match o.type:
		"secourir":
			var i := incident(int(o.i))
			if i.is_empty():
				village.gens._suivant(p)
				return
			var b: Dictionary = village.batiments[i.b]
			village.gens._regarder(p, b.pos, dt)
			match i.genre:
				"incendie":
					i.feu -= Age6.EAU * dt
					if i.feu <= 0.0:
						_regler(i, p)
						village.gens._suivant(p)
				"vol":
					if p.temps >= Age6.ARRETER_S:
						_regler(i, p)
						village.gens._suivant(p)
				"malaise":
					if p.temps >= Age6.SOIGNER_S:
						_regler(i, p)
						p.bord = 1.0
						p.file.push_front({"type": "rentrer", "pos": i.pos})
						village.gens._suivant(p)
		"rentrer":
			if p.temps >= (VIDER if p.bord > 0.0 else 0.0):
				if p.bord > 0.0:
					p.bord = 0.0
					village._dire("soigne", {"p": p})
				village.gens._suivant(p)
		"patrouiller":
			if p.temps >= GUET_S:
				partir(p)
		"tournee":
			var b: Dictionary = village.batiments.get(int(o.get("vers", 0)), {}) if int(o.get("vers", 0)) > 0 else {}
			if not b.is_empty():
				village.gens._regarder(p, b.pos, dt)
			if p.temps < (Age6.RAMASSER_S if not b.is_empty() else Age6.VIDER_S):
				return
			if b.is_empty():
				var chez_nous := base(p)
				if not chez_nous.is_empty():
					chez_nous.recu = float(chez_nous.get("recu", 0.0)) + p.bord
				p.bord = 0.0
			else:
				p.bord += float(b.get("ordures", 0.0))
				b.ordures = 0.0
			partir(p)


## Ce qu'il fait en ce moment, en clair.
func activite(p) -> String:
	var la: bool = p.etat == "travail"
	match p.ordre.get("type", ""):
		"secourir":
			return {"pompiers": ["Va à l'incendie", "Éteint l'incendie"], "police": ["Court après un voleur", "Arrête un voleur"], "hopital": ["Va chercher un malade", "Soigne un malade"]}.get(p.equipe, ["", ""])[int(la)]
		"rentrer":
			return "Ramène un malade à l'hôpital" if p.bord > 0.0 else "Rentre " + a_la_base(p)
		"patrouiller":
			return "Patrouille"
		"tournee":
			if int(p.ordre.get("vers", 0)) > 0:
				return "Ramasse les ordures" if la else "Fait sa tournée"
			return "Vide son tombereau" if la else "Va à la décharge"
	return "De garde ici" if p.garde != Vector2.INF else "Attend " + a_la_base(p)


## « à la caserne », « au commissariat »
func a_la_base(p) -> String:
	return {"pompiers": "à la caserne", "police": "au commissariat", "hopital": "à l'hôpital", "eboueurs": "à la décharge"}[p.equipe]


# --- Les ordres du joueur ---------------------------------------------------------------------------------------------------

## Clic droit sur ce qui arrive : ceux dont c'est le métier y vont. Rend combien.
func secourir(qui: Array, i: Dictionary, ajouter := false) -> int:
	var l := qui.filter(func(p): return p.equipe == pour(i.genre))
	for p in l:
		village.gens.ordonner(p, {"type": "secourir", "i": i.n, "pos": i.pos}, ajouter)
	return l.size()


## Une rue pour la police, qui y fait des rondes ; un quartier pour les éboueurs, qui y passent une fois. Rend ceux que cela concerne.
func confier(qui: Array, q: Vector2, ajouter := false) -> Array:
	var l := qui.filter(func(p): return p.equipe in ["police", "eboueurs"])
	for p in l:
		village.gens.ordonner(p, {"type": "patrouiller", "pos": q, "coins": 4} if p.equipe == "police" else {"type": "tournee", "pos": q, "r": Age6.QUARTIER}, ajouter)
	return l


## Un ordre du joueur dit aussi où elle attendra ensuite : là où il l'a envoyée, ou à son bâtiment.
func retenir(p, o: Dictionary) -> void:
	if o.type in ["aller", "patrouiller"]:
		p.garde = o.pos
	p.ronde = o.type == "patrouiller"


## De retour à leur bâtiment, et à son service.
func rentrer(qui: Array, ajouter := false) -> void:
	for p in qui.filter(func(x): return x.equipe != ""):
		p.garde = Vector2.INF
		village.gens.ordonner(p, {"type": "rentrer", "pos": poste(p)}, ajouter)


# --- Sauvegarde ---------------------------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"depuis": depuis, "tirage": tirage.duplicate(), "bilans": bilans.duplicate(true), "numero": _numero, "alea": str(alea.state), "graine": str(alea.seed),
		"incidents": incidents.map(func(i): return i.merged({"pos": [i.pos.x, i.pos.y]}, true))}


## Absentes d'une partie d'avant la version 24. À appeler avant les personnes : leurs ordres citent les incidents.
func lire(d: Dictionary) -> void:
	depuis = float(d.get("depuis", 0.0))
	_numero = int(d.get("numero", 1))
	if d.has("alea"):
		alea.seed = int(str(d.graine))
		alea.state = int(str(d.alea))
	for genre in Age6.INCIDENTS:
		if (d.get("tirage", {}) as Dictionary).has(genre):
			tirage[genre] = float(d.tirage[genre])
		bilans[genre] = (d.get("bilans", {}) as Dictionary).get(genre, [0, 0]).map(func(x): return int(x))
	incidents.clear()
	for e in d.get("incidents", []):
		incidents.append({"n": int(e.n), "genre": str(e.genre), "b": int(e.b), "pos": Vector2(e.pos[0], e.pos[1]), "t": float(e.t), "feu": float(e.feu)})
