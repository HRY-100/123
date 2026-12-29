extends RefCounted
## Les personnes du camp et leurs ordres, comme dans Age of Empires : elles vont où on leur
## dit, récoltent, bâtissent, cultivent, élèvent, fabriquent, capturent, rapportent au dépôt le plus
## proche et reprennent d'elles-mêmes, à pied, avec un chariot ou en bateau. Sans affichage. Ce que les
## évolutions changent est dans village.gd ; les coups et les raids, dans combat.gd ; ce que font seuls ceux qui se
## sont installés dans une zone, dans zones.gd ; ce que font les équipes de la ville, dans equipes.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Village := preload("res://bench/ages/village.gd")
const Combat := preload("res://bench/ages/combat.gd")
const Zones := preload("res://bench/ages/zones.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Age7 := preload("res://bench/ages/age7.gd")
const Equipes := preload("res://bench/ages/equipes.gd")

const VITESSE := 3.0          # m/s [PI] : 20 par minute quand la ressource est à 30 m (règle de l'arbre)
const VOL_S := 0.45           # vol de la lance
const CHERCHE := 45.0         # ressource épuisée : on cherche la même à moins de… (m) [PI]
const MACHINE_R := 1.5        # place d'une machine de siège (m)
const VIE := 25               # points de vie de qui ne porte pas d'arme [PI]
const NOMS := [["Aro", false], ["Buna", true], ["Dagan", false], ["Ilma", true], ["Koro", false], ["Neya", true], ["Taum", false], ["Wena", true]]   # [PI]
## Celles qui rejoignent le camp : une racine, puis « a » pour une femme et « o » pour un homme [PI].
const RACINES := ["Ag", "Bel", "Dar", "En", "Gor", "Hal", "Ir", "Jen", "Kel", "Lun", "Mar", "Nor", "Or", "Pel", "Ran", "Sel", "Tor", "Ul", "Var", "Yen", "Zel", "Bran", "Ten", "Sor", "Mil", "Ket"]
const MODES := ["recolter", "cultiver", "elever"]                 # travaux où l'on rapporte une charge
const SOUCIS := ["impossible", "epuise", "complet", "plein", "inactif"]
const METIERS := {"parcelles": "cultiver", "ferme": "elever", "poterie": "fabriquer", "tissage": "fabriquer", "echoppe": "fabriquer", "imprimerie": "fabriquer", "manufacture_tissus": "fabriquer", "mine": "fabriquer", "puits": "fabriquer"}   # ce que l'on fait à ce bâtiment
const OUVRAGES := {"poterie": ["Va à la poterie", "Façonne une poterie"], "tissage": ["Va tisser", "Tisse"],   # en y allant, puis en y travaillant
	"echoppe": ["Va à l'atelier", "Travaille le bois et la pierre"], "imprimerie": ["Va à l'imprimerie", "Imprime un livre"],
	"manufacture": ["Va à la manufacture", "Travaille à la manufacture"], "fabrique": ["Va à la fabrique", "Fait des biens à vendre"], "bureau": ["Va au bureau", "Travaille au bureau"],
	"usine": ["Va à l'usine", "Travaille à l'usine"], "mine": ["Va à la mine", "Extrait du charbon"], "puits": ["Va au puits", "Tire du pétrole"]}


class Personne extends RefCounted:
	var n := 0
	var nom := ""
	var femme := false
	var ancetre := ""                   # Âge II : de qui elle descend, au camp de l'Âge I
	var pos := Vector2.ZERO
	var cap := 0.0                      # vers où elle regarde (0 = +Z)
	var etat := "repos"                 # repos, marche, vers, travail, retour, chasse, capture, mene, accoste, debarque, combat, mort
	var ordre := {}                     # ordre en cours
	var file: Array = []                # ordres suivants (Maj + clic droit)
	var chemin := PackedVector2Array()
	var pas := 0
	var place := Vector2.INF            # endroit où elle travaille
	var charge := 0
	var porte := ""                     # genre de ce qu'elle porte
	var temps := 0.0                    # temps du geste en cours
	var refaire := 0.0                  # chasse : prochain calcul du chemin ; champ : prochain pas de côté
	var vie := float(VIE)
	var arme := ""                       # combattant : defenseur, frondeur, archer, ou un soldat de l'Âge III
	var formation := ""                 # celle où il se range : age3.gd
	var serre := false                  # assez des siens l'entourent : elle compte
	var renfort := false                # envoyée par un voisin, le temps d'un raid
	var calme := 1000.0                 # secondes depuis le dernier coup reçu
	var vitesse := 0.0                  # vitesse réelle, pour l'animation
	var chariot := false                # elle en mène un : cinq charges au lieu d'une
	var bateau := 0                     # camp de pêche dont elle a pris le bateau
	var embarque := 0                   # camp de pêche où elle va le prendre
	var quai := Vector2.ZERO            # où elle le rendra
	var habitant := 0                   # Âge III : sa maison, une fois installée dans une zone ; elle ne se dirige plus
	var poste := 0                      # bâtiment où elle a son métier
	var prete := 0.0                    # coup de main : secondes pendant lesquelles elle se dirige encore
	var oisif := 0.0                    # secondes sans rien à faire
	var gagne := 0.0                    # pièces de la journée en cours
	var salaire := 0.0                  # et de la précédente
	var compte := 0.0                   # secondes de cette journée
	var forme := false                  # Âge VI : passée par l'école publique
	var rappel := {}                    # réserviste : ce qu'il faisait avant l'alerte
	var equipe := ""                    # Âge VI : pompiers, police, hopital, eboueurs ; voir equipes.gd
	var depart := 0                     # bâtiment d'où elle part
	var garde := Vector2.INF            # où le joueur l'a placée
	var ronde := false                  # et elle y fait des rondes
	var bord := 0.0                     # ordures dans le tombereau, ou malade dans l'ambulance

	func genre() -> String:             # ce qu'elle récolte
		return str(ordre.get("genre", ""))

	func bat() -> int:                  # bâtiment où elle travaille, −1 sinon
		return int(ordre.get("b", -1))

	func obeit() -> bool:               # elle se dirige
		return habitant == 0 or prete > 0.0 or arme != ""

	func absente() -> bool:             # habitant qui donne un coup de main, ou que la réserve a appelé
		return prete > 0.0 or arme != ""

	func dedans() -> bool:              # chez elle, au château ou dans une manufacture, porte fermée
		return etat == "travail" and (ordre.get("type", "") in ["chez", "abriter"] or ordre.get("dedans", false))


var monde: Monde
var village: Village
var combat: Combat
var gens: Array[Personne] = []
var stock := {Monde.RES_NOURRITURE: 0, Monde.RES_BOIS: 0, Monde.RES_PIERRE: 0, "or": 0, "poterie": 0, "tissu": 0, "bien": 0, "livre": 0, "charbon": 0, "petrole": 0}
var lances: Array[Dictionary] = []     # en l'air : {de, animal, t}
var sur := Callable()                  # (événement, données) : affichage et interface
var _numero := 1                       # de la prochaine personne ; celui d'un mort ne resservira pas


## Le camp dressé, ils sont en arc devant la tente, autour du feu ; sinon ils arrivent.
func creer() -> void:
	for k in NOMS.size():
		var p := _nouvelle()
		var a := PI * 0.5 + (k - 3.5) * 0.42
		p.pos = monde.site + Monde.FEU + Vector2(cos(a), sin(a)) * 3.4
		p.cap = atan2(-cos(a), -sin(a))
	if not village.monte():
		_arriver()


## Le premier matin : le premier tire la charrette, les autres marchent avec lui jusqu'à l'endroit du camp.
func _arriver() -> void:
	var z := monde.zone(monde.site)
	var d_ou := monde.site
	var mieux := INF
	for k in 16:   # le côté d'où le chemin est le plus droit
		var q := monde.point_libre(monde.site + Vector2.from_angle(PI * 0.5 + TAU * k / 16.0) * Age.ARRIVEE, z)
		if q == Vector2.INF or q.distance_to(monde.site) < Age.ARRIVEE * 0.6:
			continue
		var l := Monde.longueur(q, monde.chemin(q, monde.site))
		if l < mieux - 1.0:
			mieux = l
			d_ou = q
	var u := (monde.site - d_ou).normalized() if d_ou != monde.site else Vector2.UP
	for k in gens.size():
		@warning_ignore("integer_division")
		var q := d_ou + u.orthogonal() * (0.0 if k == 0 else (2.0 if k % 2 == 1 else -2.0)) - u * (2.2 * ((k - 1) / 2) - 1.0 if k > 0 else 0.0)
		q = monde.point_libre(q, z)
		gens[k].pos = q if q != Vector2.INF else d_ou
		gens[k].cap = atan2(u.x, u.y)
	village.charrette.merge({"par": gens[0].n, "pos": gens[0].pos - u * Age.BRANCARDS, "cap": gens[0].cap}, true)
	if d_ou != monde.site:
		aller(gens, monde.site)
		for p in gens:   # tous au pas de la charrette
			p.ordre["allure"] = Age.TIRER


# --- La charrette du premier jour ------------------------------------------------------------

func tire(p: Personne) -> bool:
	return p.n > 0 and int(village.charrette.get("par", 0)) == p.n


## La charrette suit qui la tire ; posée, elle reste où elle est.
func _trainer() -> void:
	if int(village.charrette.get("par", 0)) == 0:
		return
	var p := personne(village.charrette.par)
	if p == null:
		village.charrette.par = 0
		return
	var d: Vector2 = p.pos - village.charrette.pos
	if d.length() > Age.BRANCARDS:
		village.charrette.pos = p.pos - d.normalized() * Age.BRANCARDS
	if d.length() > 0.2:
		village.charrette.cap = atan2(d.x, d.y)


## Une seule de ces personnes va prendre les brancards, la plus proche ; les autres l'accompagnent.
func tirer(qui: Array, ajouter := false) -> void:
	var c: Dictionary = village.charrette
	if qui.is_empty() or c.is_empty():
		return
	var mieux: Personne = _la_plus_proche(qui, c.pos)
	ordonner(mieux, {"type": "tirer", "pos": c.pos}, ajouter)
	aller(qui.filter(func(p): return p != mieux), c.pos, ajouter)


## Quelqu'un amène la charrette à ce chantier, ou va la chercher.
func vient(b: Dictionary) -> bool:
	return gens.any(func(p): return p.ordre.get("type", "") == "tirer" or (tire(p) and p.bat() == b.n))


static func _la_plus_proche(qui: Array, q: Vector2) -> Personne:
	return qui.reduce(func(a, b): return b if b.pos.distance_squared_to(q) < a.pos.distance_squared_to(q) else a)


## La grande tente se bâtit avec ce qui est sur la charrette : qui la tire y va, sinon le plus proche de ceux
## qui bâtissent va la chercher d'abord.
func _amener(qui: Array, b: Dictionary, ajouter: bool) -> void:
	if qui.is_empty() or village.charrette_a(b):
		return
	var p := personne(village.charrette.par) if int(village.charrette.par) > 0 else null
	if p == null:
		p = _la_plus_proche(qui, village.charrette.pos)
		ordonner(p, {"type": "tirer", "pos": village.charrette.pos}, ajouter)
		ordonner(p, ordre_au("batir", b), true)
	elif not p in qui:
		ordonner(p, ordre_au("batir", b))


func _nouvelle() -> Personne:
	var p := Personne.new()
	p.n = _numero
	_numero += 1
	p.vie = village.vie_max()
	_nommer(p)
	gens.append(p)
	return p


## Prénom et sexe de la n-ième personne, selon l'âge. Jamais deux vivants du même prénom.
func _nommer(p: Personne) -> void:
	var k := p.n - 1
	if village.age == 1 and k < NOMS.size():
		p.nom = NOMS[k][0]
		p.femme = NOMS[k][1]
		return
	if village.age == 1:
		k -= NOMS.size()
	p.femme = k % 2 == 0
	var racines: Array = [RACINES, Age2.RACINES, Age3.RACINES, Age4.RACINES, Age5.RACINES, Age6.RACINES, Age7.RACINES][village.age - 1]
	var toutes: Array = [[["a", "o"]], Age2.FINS, Age3.FINS, Age4.FINS, Age5.FINS, Age6.FINS, Age7.FINS][village.age - 1]
	for _essai in racines.size() * toutes.size():
		@warning_ignore("integer_division")
		var fins: Array = toutes[(k / 2 / racines.size()) % toutes.size()]
		@warning_ignore("integer_division")
		p.nom = racines[(k / 2) % racines.size()] + fins[int(not p.femme)]
		if not gens.any(func(q): return q != p and q.nom == p.nom):
			return
		k += 2


## Passage d'âge : chacun est remplacé par un descendant, à la même place et au même travail.
func generations() -> void:
	for p in gens:
		p.ancetre = p.nom
		p.vie = village.vie_max(p)
		_nommer(p)


## Une personne nomade rejoint le camp devant ce bâtiment, puis va au point de ralliement. arme : elle
## vient pour combattre.
func accueillir(b: Dictionary, arme := "") -> Personne:
	var p := _nouvelle()
	p.arme = arme
	p.vie = village.vie_max(p)
	var devant := monde.site + Vector2(0.0, 9.0) if b.type == "tente" else village.devant(b)
	p.pos = monde.point_libre(devant + Vector2.from_angle(p.n * 2.4) * 0.8)
	var r: Dictionary = b.ralliement
	if r.has("g") and monde.gisements.has(r.g):
		recolter([p], monde.gisements[r.g])
	elif r.has("b") and village.batiments.has(r.b):
		employer([p], village.batiments[r.b])
	elif r.has("genre") and arme == "":   # la ressource du ralliement est épuisée : la même, tout près
		p.ordre = {"type": "recolter", "g": 0, "genre": r.genre, "pos": r.pos}
		_chercher(p)
	elif r.has("pos"):
		aller([p], r.pos)
	return p


## Personnes de chez nous.
func nombre() -> int:
	return gens.reduce(func(n, p): return n + int(not p.renfort), 0)


## Celles qui ont leur maison dans une zone.
func chez_eux() -> int:
	return gens.reduce(func(n, p): return n + int(p.habitant > 0), 0)


## Et qui vivent leur vie.
func installes() -> Array:
	return gens.filter(func(p): return not p.obeit())


## Quelqu'un de la famille prend la suite d'un habitant.
func naitre(q: Vector2) -> Personne:
	var p := _nouvelle()
	p.pos = q
	return p


## Un combattant d'une cité alliée arrive ici.
func renforcer(q: Vector2, arme: String) -> Personne:
	var p := _nouvelle()
	p.arme = arme
	p.renfort = true
	p.vie = village.vie_max(p)
	p.pos = q
	return p


## Elle s'en va pour de bon.
func quitter(p: Personne) -> void:
	_lacher(p)
	gens.erase(p)
	_dire("quitte", {"p": p})


func personne(n: int) -> Personne:
	for p in gens:
		if p.n == n:
			return p
	return null


## Elle a perdu tous ses points de vie. Son chariot revient à la menuiserie, sa bête reste là.
func mourir(p: Personne) -> void:
	_lacher(p)
	rendre_chariot(p)
	village.zones.perdre(p)
	gens.erase(p)
	p.etat = "mort"
	p.vitesse = 0.0
	_dire("mort", {"p": p})


## Son chariot revient à la menuiserie.
func rendre_chariot(p: Personne) -> void:
	var l := village.finis("menuiserie")
	if p.chariot and not l.is_empty():
		l[0].chariots += 1
	p.chariot = false


## Les soucis de qui vit sa vie ne regardent pas le joueur.
func _dire(quoi: String, d := {}) -> void:
	if quoi in SOUCIS and d.has("p") and not d.p.obeit():
		return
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
	var f := formation(qui)
	var front := _front(f, qui.size())
	var ecart: float = Age3.FORMATIONS[f].ecart
	var places := []
	for k in qui.size():
		@warning_ignore("integer_division")
		var rang := k / front
		var dans := mini(front, qui.size() - rang * front)
		places.append(but + droite * ((k % front) - (dans - 1) * 0.5) * ecart - avant * rang * ecart)
	# En formation, tous vont du même pas, les mieux protégés devant, les tireurs derrière, les machines en dernier.
	var o := {"type": "aller"}
	var rangs := {}
	if f != "":
		for p: Personne in qui:
			rangs[p] = int(combat.arme(p).get("rang", 2 if combat.portee(p) == 0.0 else 3))
		if qui.size() >= Age3.SERRES:
			o["allure"] = qui.reduce(func(v, p): return minf(v, combat.allure(p)), INF) * float(Age3.FORMATIONS[f].get("allure", 1.0))
	# Les plus à droite vont à droite, les plus avancés devant : personne ne se croise.
	var reste := qui.duplicate()
	for q: Vector2 in places:
		var devant: int = rangs.values().min() if f != "" else 0
		var mieux: Personne = null
		var dmin := INF
		for p: Personne in reste:
			if f != "" and rangs[p] != devant:
				continue
			var r := _depart(p, ajouter) - milieu
			var d := (r - (q - but)).length_squared()
			if d < dmin:
				dmin = d
				mieux = p
		reste.erase(mieux)
		rangs.erase(mieux)
		ordonner(mieux, o.merged({"pos": q}), ajouter)


## La formation de ce groupe : celle que tous ont prise, sinon aucune.
static func formation(qui: Array) -> String:
	var f: String = qui[0].formation if not qui.is_empty() else ""
	return f if qui.all(func(p): return p.formation == f) else ""


## Combien de front.
static func _front(f: String, n: int) -> int:
	match f:
		"ligne": return maxi(ceili(n * 0.5), mini(n, 5))
		"colonne": return mini(n, 3)
		"carre": return ceili(sqrt(n))
	return ceili(sqrt(n * 1.6)) if n > 1 else 1


## Ces combattants prennent cette formation, là où ils sont.
func former(qui: Array, f: String) -> void:
	var l := qui.filter(func(p): return p.arme != "")
	if l.is_empty():
		return
	for p: Personne in l:
		p.formation = f
		p.serre = false
	var milieu: Vector2 = l.reduce(func(c, p): return c + p.pos, Vector2.ZERO) / l.size()
	var libres := l.filter(func(p): return p.etat != "combat")   # au combat, on ne quitte pas l'ennemi des yeux
	var devant := Vector2.from_angle(PI * 0.5 - l[0].cap)
	aller(libres, milieu + devant * 0.5)


func _depart(p: Personne, ajouter: bool) -> Vector2:
	if ajouter and not p.file.is_empty() and p.file[-1].has("pos"):
		return p.file[-1].pos
	return p.pos


## Le travail que l'on fait à ce bâtiment : le bâtir, le cultiver, y soigner les bêtes, y déposer.
func employer(qui: Array, b: Dictionary, ajouter := false) -> void:
	if not b.fini:
		_au_batiment("batir", qui, b, ajouter)
		if b.n == 0:
			_amener(qui, b, ajouter)
	elif not village.en_service(b) or b.get("chez", 0) > 0:   # rien à y faire : on va seulement devant
		if not village.en_service(b):
			_dire("inactif", {"b": b})
		aller(qui, village.devant(b), ajouter)
	elif METIERS.has(b.type):
		_au_batiment(METIERS[b.type], qui, b, ajouter)
	elif b.type == "menuiserie" and (b.chariots > 0 or qui.any(func(p): return p.chariot)):
		# Qui n'a pas de chariot en prend un ; si tous en ont, tous le rendent.
		var a_pied := qui.filter(func(p): return not p.chariot)
		_au_batiment("chariot", a_pied if not a_pied.is_empty() else qui, b, ajouter)
	else:
		var charges := qui.filter(func(p): return p.charge > 0 and p.porte in village.infos(b).depots)
		deposer(charges, ajouter, b.n)
		aller(qui.filter(func(p): return not p in charges), village.devant(b), ajouter)


func _au_batiment(type: String, qui: Array, b: Dictionary, ajouter: bool) -> void:
	for p: Personne in qui:
		ordonner(p, ordre_au(type, b), ajouter)


static func ordre_au(type: String, b: Dictionary) -> Dictionary:
	var o := {"type": type, "b": b.n, "pos": b.pos}
	if type in MODES:
		o["genre"] = "grain" if type == "cultiver" else "lait"
	return o


## Capture vivante ; une seule personne par bête, les autres prennent les suivantes du troupeau.
func capturer(qui: Array, a: Dictionary, ajouter := false) -> void:
	var betes := monde.animaux.filter(func(b): return b.espece == "chevre" and Monde.sauvage(b) and b.pos.distance_to(a.pos) < CHERCHE)
	betes.sort_custom(func(x, y): return x.pos.distance_squared_to(a.pos) < y.pos.distance_squared_to(a.pos))
	for k in qui.size():
		var b: Dictionary = betes[mini(k, betes.size() - 1)] if not betes.is_empty() else a
		ordonner(qui[k], {"type": "capturer", "a": b.n, "pos": b.pos}, ajouter)


## Ces combattants vont abattre ce mur du repaire, ou la maison du chef ; s'il faut une brèche, ils la font.
func assaillir(qui: Array, n: int, ajouter := false) -> void:
	for e in combat.repaire.partager(qui.filter(func(p): return p.arme != ""), n):
		ordonner(e[0], {"type": "assaillir", "m": e[1], "pos": combat.repaire.pieces[e[1]].pos}, ajouter)


## Une personne sans arme peut se battre aussi ; ensuite, elle reprend son travail. Une machine de siège ne
## frappe que les murs, une bombarde aussi ; derrière le sien, un garde ne s'atteint que de loin.
func attaquer(qui: Array, x: Combat.Pillard, ajouter := false) -> void:
	if x.garde:
		var dehors := qui.filter(func(p): return combat.siege(p) or not combat.repaire.atteint(p, x.pos))
		assaillir(dehors, combat.repaire.mur_pres(x.pos).get("n", 0), ajouter)
		qui = qui.filter(func(p): return not p in dehors)
	for p: Personne in qui.filter(func(q): return not combat.siege(q)):
		var o := {"type": "attaquer", "r": x.n, "pos": x.pos}
		var avant: Dictionary = p.ordre if p.ordre.get("type", "") != "attaquer" else p.ordre.get("reprendre", {})
		if p.arme == "" and not ajouter and not avant.is_empty() and avant.type != "mener":
			o["reprendre"] = avant.duplicate()
		ordonner(p, o, ajouter)


## Elles entrent au château ; en sortant, elles reprendront ce qu'elles faisaient. alarme : la cloche les appelle, elles ressortiront
## seules à la fin du raid.
func abriter(qui: Array, b: Dictionary, ajouter := false, alarme := false) -> void:
	for p: Personne in qui:
		var o := {"type": "abriter", "b": b.n, "pos": b.pos}
		if alarme:
			o["alarme"] = true
		var avant: Dictionary = p.ordre.get("reprendre", p.ordre)
		if p.obeit() and not ajouter and avant.get("type", "") in Village.Chateau.TRAVAUX:
			o["reprendre"] = avant.duplicate()
		ordonner(p, o, ajouter)


## Elle sort de l'abri, ou renonce à y aller.
func quitter_l_abri(p: Personne) -> void:
	var o: Dictionary = p.ordre
	if p.file.is_empty() and o.has("reprendre"):
		p.ordre = {}
		reprendre(p, o.reprendre)
	else:
		_suivant(p)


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
	village.zones.perimer()   # une maison qui attendait quelqu'un redevient libre
	for p: Personne in qui:
		p.file.clear()
		_lacher(p)
		_repos(p)


func ordonner(p: Personne, o: Dictionary, ajouter := false) -> void:
	if p.arme != "" and not o.type in ["aller", "attaquer", "assaillir"]:   # un combattant ne travaille pas : il y va
		o = {"type": "aller", "pos": o.pos}
	if p.equipe != "":                 # une équipe fait son métier, ou va où on la place
		if not o.type in Equipes.GESTES:
			o = {"type": "aller", "pos": o.pos}
		village.equipes.retenir(p, o)
	if ajouter and not p.ordre.is_empty():
		p.file.append(o)
		return
	if not p.file.is_empty():
		p.file.clear()
		village.zones.perimer()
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


## Reprend un travail interrompu : le sac plein, elle va d'abord le vider.
func reprendre(p: Personne, o: Dictionary) -> void:
	if o.type in MODES and p.charge > 0 and p.charge >= capacite(p, p.porte):
		p.ordre = o
		_rentrer(p)
	else:
		_commencer(p, o)


func _commencer(p: Personne, o: Dictionary) -> void:
	if o.type != "mener" and not is_same(o, p.ordre):
		_lacher(p)
	if tire(p) and not o.type in ["aller", "tirer", "batir"]:   # un autre travail : elle pose les brancards
		village.charrette.par = 0
	p.ordre = o
	p.place = Vector2.INF
	p.temps = 0.0
	p.embarque = 0
	if p.bateau > 0 and not (o.type == "recolter" and o.genre == "poisson" and village.ouvert(p.bateau)):
		_accoster(p)   # d'abord rendre le bateau
		return
	match o.type:
		"aller":
			var q := monde.point_libre(o.pos, monde.zone(p.pos))
			if q == Vector2.INF or not _marcher_vers(p, q):
				_dire("impossible", {"p": p})
				_suivant(p)
				return
			p.etat = "marche"
		"tirer":
			var c: Dictionary = village.charrette
			if c.is_empty() or int(c.par) > 0 or not _marcher_vers(p, monde.autour(c.pos, 1.6, p.pos)):
				_suivant(p)
				return
			p.etat = "vers"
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
		"batir", "cultiver", "elever", "fabriquer", "chariot", "abriter":
			var b: Dictionary = village.batiments.get(o.b, {})
			if b.is_empty() or (o.type == "batir") == b.fini or (b.fini and not village.en_service(b)):
				if not b.is_empty() and b.fini and o.type != "batir":
					_dire("inactif", {"b": b})
				_suivant(p)
				return
			_approcher_batiment(p, b)
		"installer", "courses", "chez", "tenir", "flaner":
			village.zones.partir(p)
		"secourir", "patrouiller", "tournee", "rentrer":
			village.equipes.partir(p)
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
		"attaquer":
			if combat.pillard(o.r) == null:
				_suivant(p)
				return
			p.etat = "combat"
			p.refaire = 0.0
		"assaillir":
			if not combat.repaire.debout():
				_suivant(p)
				return
			p.etat = "combat"
			p.refaire = 0.0


## Personnes dont l'ordre en cours est ce travail, dans ce bâtiment.
func _attaches(b: Dictionary, type: String, sauf: Personne = null) -> Array:
	return gens.filter(func(q): return q != sauf and ((q.ordre.get("type", "") == type and q.bat() == b.n) or (q.poste == b.n and b.fini)))   # un poste reste à son habitant


## Au travail dans ce bâtiment : arrivées au moins une fois, même parties déposer.
func occupes(n: int, type: String) -> int:
	return gens.filter(func(q): return q.ordre.get("la", false) and q.ordre.type == type and q.bat() == n).size()


func _places_max(type: String, b: Dictionary) -> int:
	return {"cultiver": village.par_parcelle(), "elever": 4, "fabriquer": village.par_atelier(b), "abriter": Age4.ABRI}.get(type, 999)


func _approcher_batiment(p: Personne, b: Dictionary) -> void:
	var type: String = p.ordre.type
	var autres := _attaches(b, type, p)
	var q := Vector2.INF
	var dedans: bool = type == "abriter" or (type == "fabriquer" and (village.grand(b) or b.type == "bureau" or b.type == "fabrique" and b.habitant != p.n))   # le maître d'une fabrique, lui, travaille devant sa porte
	if type == "fabriquer":
		p.ordre.dedans = dedans
	if autres.size() < _places_max(type, b) and dedans:
		q = monde.point_libre(village.zones.porte(b), monde.zone(p.pos))
	elif autres.size() < _places_max(type, b):
		q = village.place(b, p.pos, autres.map(func(o): return o.place).filter(func(o): return o != Vector2.INF), monde.zone(p.pos), type == "cultiver")
	if q == Vector2.INF:   # complet : le même travail, à côté
		if p.obeit():
			_autre_batiment(p, b)
		else:
			p.poste = 0
			_repos(p)
		return
	p.ordre.pos = b.pos
	p.place = q
	p.etat = "vers"
	if p.pos.distance_to(q) > 0.15 and not _marcher_vers(p, q):
		_dire("impossible", {"p": p})
		p.poste = 0
		_repos(p)


func _autre_batiment(p: Personne, sauf: Dictionary) -> void:
	var type: String = p.ordre.type
	var mieux := {}
	for b in village.batiments.values():
		if b.n == sauf.n or b.pos.distance_to(sauf.pos) > CHERCHE:
			continue
		var bon: bool = not b.fini if type == "batir" else village.en_service(b) and b.get("chez", 0) == 0 and b.type == sauf.type and _attaches(b, type, p).size() < _places_max(type, b)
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
func degager(c: Vector2, r: float, b := {}) -> void:   # b : le bâtiment qui remplit ce carré
	var plein := not b.is_empty()
	var pris := []
	for p in gens:
		var e: Vector2 = (p.pos - c).abs()
		if p.etat in ["repos", "travail"] and (maxf(e.x, e.y) if plein else e.length()) < r + 0.3:
			var d := (p.pos - c).normalized() if p.pos.distance_to(c) > 0.1 else Vector2.DOWN
			if p.etat == "repos":
				var q: Vector2 = village.au_mur(b, p.pos, 0, pris) if plein else c + d * (r + 1.5)
				pris.append(q)
				q = q if q != Vector2.INF else c + d * (r * 1.4 + 1.5)
				if p.equipe != "":     # elle se pousse, sans changer de poste
					_commencer(p, {"type": "aller", "pos": q, "seul": true})
				else:
					aller([p], q)
			else:
				_commencer(p, p.ordre)
		elif not p.chemin.is_empty() and p.pas < p.chemin.size():
			_marcher_vers(p, p.chemin[-1])


## Un passage vient de disparaître : chacun refait son chemin, ou s'arrête s'il n'y en a plus.
func rechercher_chemins() -> void:
	for p in gens:
		if p.bateau == 0 and not p.chemin.is_empty() and p.pas < p.chemin.size() and not _marcher_vers(p, p.chemin[-1]):
			_dire("impossible", {"p": p})
			_suivant(p)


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


## Où se mettre pour récolter cela : à côté, ou en bateau. Rend le point et le camp de pêche où
## prendre d'abord un bateau (0 : aucun) ; Vector2.INF si ce n'est pas possible.
func _poste(p: Personne, g: Dictionary, z: int) -> Array:
	if p.bateau > 0:
		var q := monde.place_en_mer(g, p.pos, _pris(g, p))
		return [q if q != Vector2.INF and not monde.chemin_eau(p.pos, q).is_empty() else Vector2.INF, 0]
	if g.genre == "poisson":
		var b := village.bateau_pour(p.pos, g)
		if not b.is_empty() and _pris(g, p).size() < int(Monde.GENRES.poisson.monde):
			return [village.quai(b), b.n]
	return [monde.place(g, p.pos, _pris(g, p), z), 0]


## Va se placer devant la ressource ; si elle est entourée, prend la voisine.
func _approcher(p: Personne, g: Dictionary) -> void:
	var l := _poste(p, g, monde.zone(p.pos))
	var q: Vector2 = l[0]
	if q == Vector2.INF:
		if g.get("large", false) and p.bateau == 0:
			_dire("sans_bateau", {"p": p})
		_chercher(p, g.pos, g.n)
		return
	p.ordre.g = g.n
	p.ordre.pos = g.pos
	p.place = q
	p.etat = "vers"
	p.embarque = l[1]
	if p.embarque > 0:   # à pied jusqu'à la rive, puis quelques pas dans l'eau
		if _marcher_vers(p, monde.point_libre(q, monde.zone(p.pos))):
			p.chemin.append(q)
			return
		p.embarque = 0   # la rive est coupée d'ici : à pied, si le banc est assez près du bord
		q = monde.place(g, p.pos, _pris(g, p), monde.zone(p.pos))
		p.place = q
		if q == Vector2.INF:
			_dire("impossible", {"p": p})
			_repos(p)
			return
	elif p.bateau > 0:
		p.chemin = monde.chemin_eau(p.pos, q)
		p.pas = 0
		return
	if p.pos.distance_to(q) > 0.15 and not _marcher_vers(p, q):
		_dire("impossible", {"p": p})
		_repos(p)


## Même ressource, la plus proche. Rien à portée : elle rapporte ce qu'elle a, puis attend.
func _chercher(p: Personne, autour := Vector2.INF, sauf := 0) -> void:
	var genre := p.genre()
	var c: Vector2 = autour if autour != Vector2.INF else p.ordre.get("pos", p.pos)
	var liste := []
	for g in monde.pres(c, Age2.BATEAU_LOIN if p.bateau > 0 else CHERCHE):
		if g.genre == genre and g.n != sauf:
			liste.append([g.pos.distance_to(c) + g.pos.distance_to(p.pos) * 0.3, g])
	liste.sort_custom(func(a, b): return a[0] < b[0])
	var z := monde.zone(p.pos)
	for e in liste.slice(0, 24):
		if _poste(p, e[1], z)[0] != Vector2.INF:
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
	if p.bateau > 0:   # à son camp de pêche, sans descendre
		p.chemin = monde.chemin_eau(p.pos, p.quai)
		p.pas = 0
		return
	var voulu: int = p.bat() if p.ordre.type == "deposer" else -1
	var vers: Array = village.zones.debouche(p) if not p.obeit() else []
	if not _marcher_vers(p, (village.depot(p.pos, p.porte, voulu) if vers.is_empty() else vers)[1]):
		_dire("impossible", {"p": p})
		_repos(p)


# --- Bateaux -----------------------------------------------------------------------------

## Ramène le bateau au quai, puis descend et fait ce qu'elle a à faire.
func _accoster(p: Personne) -> void:
	p.etat = "accoste"
	p.place = Vector2.INF
	p.chemin = monde.chemin_eau(p.pos, p.quai)
	p.pas = 0


func _debarquer(p: Personne) -> void:
	p.bateau = 0
	p.etat = "debarque"
	p.chemin = PackedVector2Array([monde.point_libre(p.quai)])
	p.pas = 0


## Ce camp de pêche n'existe plus : ceux qui ont un de ses bateaux rentrent, et continuent à pied.
func sans_bateau(n: int) -> void:
	for p in gens:
		if p.bateau == n or p.embarque == n:
			if p.ordre.is_empty():
				_accoster(p)
			else:
				_commencer(p, p.ordre)


## Bateaux de ce camp qui sont pris, ou vers lesquels quelqu'un va.
func en_bateau(n: int) -> int:
	return gens.filter(func(p): return p.bateau == n or p.embarque == n).size()


# --- Le temps passe ----------------------------------------------------------------------

## Ce que cette personne porte avant de rentrer, et ce qu'elle récolte par seconde.
func capacite(p: Personne, genre: String) -> int:
	return village.capacite(genre) * (int(Age2.PECHE) if p.bateau > 0 else (village.charges() if p.chariot else 1))


func cadence(p: Personne, genre: String) -> float:
	return village.cadence(genre) * (Age2.PECHE if p.bateau > 0 else 1.0) * village.vapeur.savoir_faire(p)


func avancer(dt: float) -> void:
	var chantiers := {}                # bâtiment → personnes qui y travaillent
	for p in gens:
		var avant := p.pos
		match p.etat:
			"repos":
				if not p.obeit():
					p.oisif += dt
					if p.oisif >= 1.0:
						p.oisif = 0.0
						village.zones.suite(p)
				elif not p.file.is_empty():
					_suivant(p)
				elif p.equipe != "":
					p.oisif += dt
					if p.oisif >= 1.0:
						p.oisif = 0.0
						village.equipes.suite(p)
				else:
					combat.guetter(p)
			"marche":
				if _marcher(p, dt):
					_suivant(p)
				elif p.ordre.get("garde", false):   # il revenait à son poste
					combat.guetter(p)
			"combat":
				combat.combattre(p, dt)
			"vers":   # au château, on entre à plusieurs de front
				if _marcher(p, dt) or (p.ordre.get("type", "") == "abriter" and p.pos.distance_to(p.place) < 2.2):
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
			"accoste":
				if _marcher(p, dt):
					_debarquer(p)
			"debarque":
				if _marcher(p, dt):
					if p.ordre.is_empty():
						_suivant(p)
					else:
						_commencer(p, p.ordre)
		if p.etat == "travail" and p.ordre.type in ["batir", "installer"] and p.bat() >= 0:
			chantiers[p.bat()] = int(chantiers.get(p.bat(), 0)) + 1
		p.vitesse = avant.distance_to(p.pos) / dt if dt > 0.0 else 0.0
	for n in chantiers:
		if village.batiments.has(n):
			village.batir(village.batiments[n], chantiers[n], dt)
	_ecarter(dt)
	_trainer()
	for l in lances.duplicate():
		l.t += dt
		if l.t >= VOL_S:
			lances.erase(l)
			var a := monde.animal(l.animal)
			if not a.is_empty() and not a.mort and monde.toucher(a, l.de, village.degats()):
				_dire("abattu", {"animal": a})


## Avance sur le chemin ; vrai à l'arrivée.
func _marcher(p: Personne, dt: float) -> bool:
	var reste := VITESSE * village.allure(p.pos) * dt
	if p.arme != "":
		reste *= float(p.ordre.get("allure", combat.allure(p)))
	elif tire(p):
		reste *= Age.TIRER
	elif p.equipe != "":
		reste *= village.equipes.allure(p)
	else:
		reste *= float(p.ordre.get("allure", 1.0))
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
	if p.embarque > 0:   # la voilà à bord, si le camp de pêche est toujours là
		if village.ouvert(p.embarque):
			p.bateau = p.embarque
			p.quai = p.pos
		_commencer(p, p.ordre)
		return
	if p.ordre.type == "chariot":
		_au_chariot(p, village.batiments.get(p.bat(), {}))
		_suivant(p)
		return
	if p.ordre.type == "tirer":
		if int(village.charrette.get("par", 1)) == 0 and p.pos.distance_to(village.charrette.pos) < 4.0:
			village.charrette.par = p.n
		_suivant(p)
		return
	if tire(p):   # au chantier : la charrette y reste
		village.charrette.par = 0
	if p.ordre.type != "recolter":
		p.etat = "travail"
		p.temps = 0.0
		p.refaire = 7.0
		if not p.ordre.type in ["batir", "installer"]:
			p.ordre["la"] = true
		if p.ordre.type in MODES:
			_changer_de_charge(p)
		return
	if not monde.gisements.has(p.ordre.g):
		_chercher(p)
		return
	p.etat = "travail"
	p.temps = 0.0
	_changer_de_charge(p)


## À la menuiserie : elle rend son chariot, ou en prend un.
func _au_chariot(p: Personne, b: Dictionary) -> void:
	if b.is_empty() or not village.en_service(b):
		return
	if p.chariot or b.chariots > 0:
		b.chariots += 1 if p.chariot else -1
		p.chariot = not p.chariot
		_dire("attelage", {"p": p, "b": b})
	else:
		_dire("sans_chariot", {"p": p})


## Changer de ressource fait perdre ce qu'on portait, comme dans Age of Empires.
func _changer_de_charge(p: Personne) -> void:
	if p.charge > 0 and Monde.GENRES[p.porte].res != Monde.GENRES[p.genre()].res:
		p.charge = 0
	p.porte = p.genre()


func _travailler(p: Personne, dt: float) -> void:
	if p.ordre.type == "abriter":
		if not village.batiments.has(p.bat()) or not village.en_service(village.batiments[p.bat()]):
			quitter_l_abri(p)
		return
	if not p.obeit() and village.zones.pause(p, dt):
		return
	if p.ordre.type in Zones.GESTES:
		village.zones.vivre(p, dt)
		return
	if p.ordre.type in Equipes.GESTES:
		village.equipes.vivre(p, dt)
		return
	if p.ordre.type != "recolter":
		_travailler_au_batiment(p, dt)
		return
	var g: Dictionary = monde.gisements.get(p.ordre.g, {})
	if g.is_empty():
		_chercher(p)
		return
	_regarder(p, g.pos, dt)
	p.temps += dt * cadence(p, g.genre) * village.cite.ferveur(p.pos)
	var plein := capacite(p, g.genre)
	while p.temps >= 1.0 and p.charge < plein:
		p.temps -= 1.0
		p.charge += 1
		var fini := monde.prendre(g)
		_dire("pris", {"g": g, "p": p})
		if fini:
			monde.epuiser(g)
			_dire("fini", {"g": g})
			break
	if p.charge >= plein:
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
	if not village.en_service(b):   # la route a été effacée
		_dire("inactif", {"b": b})
		_suivant(p)
		return
	if p.ordre.type == "fabriquer":
		_regarder(p, b.pos, dt)
		p.temps += dt * village.cite.ferveur(b.pos) * village.rendement(b) * village.vapeur.savoir_faire(p) / Age2.FABRIQUER_S
		if p.temps >= 1.0:              # sans matières, elle attend, l'ouvrage prêt
			p.temps = p.temps - 1.0 if village.fabriquer(b) else 1.0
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
	p.temps = minf(p.temps + dt * cadence(p, p.genre()) * village.cite.ferveur(b.pos), 1.5)
	var plein := capacite(p, p.genre())
	if p.temps >= 1.0 and p.charge < plein and village.prendre(b):
		p.temps -= 1.0
		p.charge += 1
	if p.charge >= plein:
		_rentrer(p)
		return
	p.refaire -= dt
	if champ and p.refaire <= 0.0:   # on avance dans le champ
		_approcher_batiment(p, b)


## Le chantier est fini : un autre tout près, sinon le travail qui va avec, comme dans Age of Empires.
func _apres_le_chantier(p: Personne, b: Dictionary) -> void:
	if not p.file.is_empty() or not p.obeit() or p.ordre.get("seul", false):   # un ouvrier des travaux publics reprend son service
		_suivant(p)
		return
	var mieux := {}
	for o in village.batiments.values():
		if not o.fini and o.pos.distance_to(p.pos) < CHERCHE and (mieux.is_empty() or o.pos.distance_to(p.pos) < mieux.pos.distance_to(p.pos)):
			mieux = o
	if not mieux.is_empty():
		_au_batiment("batir", [p], mieux, false)
		return
	if METIERS.has(b.type):
		if village.en_service(b):
			employer([p], b)
		else:
			_repos(p)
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
	if p.charge > 0 and not p.obeit() and not village.zones.debouche(p).is_empty():   # au marché : une part pour la réserve
		var garde: int = village.zones.livrer(p)
		if garde > 0:
			_dire("depot", {"p": p, "res": Monde.RES_NOURRITURE, "combien": garde, "garde": garde})
	elif p.charge > 0:
		var res: String = Monde.GENRES[p.porte].res
		var n: int = village.transformer(p.porte, p.charge)
		var garde: int = village.garder(res, n)
		if garde < n:   # la réserve est pleine
			_dire("plein", {"p": p})
		_dire("depot", {"p": p, "res": res, "combien": n, "garde": garde})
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
	if not village.sait_capturer() or village.enclos_libre(p.pos).is_empty():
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
	if e.is_empty() or not village.en_service(e):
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
	if not _marcher_vers(p, village.aupres(e, p.pos)):
		_dire("impossible", {"p": p})
		_lacher(p)
		_suivant(p)


## Elle marche devant, la bête suit au bout de la corde.
func _conduire(p: Personne, dt: float) -> void:
	var a := monde.animal(int(p.ordre.a))
	var e: Dictionary = village.batiments.get(p.bat(), {})
	if e.is_empty() or not village.en_service(e):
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
	if p.ordre.get("type", "") == "installer":
		village.zones.perimer()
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
	var cases := {}   # case de 1 m → ceux qui s'y tiennent : on ne compare que des voisins
	for b in gens:
		if b.dedans():
			continue
		var ici := Vector2i(b.pos.floor())
		var voisins: Array[Personne] = []
		for y in range(ici.y - 1, ici.y + 2):
			for x in range(ici.x - 1, ici.x + 2):
				var l_: Variant = cases.get(Vector2i(x, y))
				if l_ != null:
					voisins.append_array(l_)
		if cases.has(ici):
			cases[ici].append(b)
		else:
			cases[ici] = [b]
		for a in voisins:
			var d := b.pos - a.pos
			var l := d.length()
			if l >= 0.62:
				continue
			d = d / l if l > 0.01 else Vector2.from_angle(a.n * 2.1)
			for e in [[a, -1.0], [b, 1.0]]:
				var p: Personne = e[0]
				if p.etat == "travail" or p.bateau > 0:
					continue
				var q: Vector2 = p.pos + d * float(e[1]) * minf(0.9 * dt, 0.62 - l)
				if monde.libre(monde.maille(q)):
					p.pos = q
	for a in gens:   # un engin de siège prend plus de place
		if not combat.siege(a):
			continue
		for b in gens:
			if b != a and combat.en_batterie(a) and combat.en_batterie(b):
				b.pos = combat.ranger(a, b, dt)
				continue
			var d := b.pos - a.pos
			var loin := MACHINE_R * (2.0 if combat.siege(b) else 1.0)
			if b == a or b.etat == "travail" or d.length() >= loin or (combat.siege(b) and b.etat == "combat" and b.chemin.is_empty()):
				continue
			var q: Vector2 = b.pos + (d.normalized() if d.length() > 0.01 else Vector2.from_angle(b.n * 2.1)) * minf(1.2 * dt, loin - d.length())
			if monde.libre(monde.maille(q)):
				b.pos = q


# --- Pour l'interface --------------------------------------------------------------------

func sans_ouvrage() -> Array:
	return gens.filter(attend)


## Cette personne n'a rien à faire. Un soldat qui monte la garde n'est pas sans ouvrage.
static func attend(p) -> bool:
	return p.arme == "" and p.equipe == "" and p.obeit() and (p.etat == "repos" or (p.etat in ["accoste", "debarque"] and p.ordre.is_empty()))


func combattants() -> Array:
	return gens.filter(func(p): return p.arme != "")


## Combien de personnes récoltent chaque ressource.
func a_la_tache() -> Dictionary:
	var out := {Monde.RES_NOURRITURE: 0, Monde.RES_BOIS: 0, Monde.RES_PIERRE: 0}
	for p in gens:
		if p.genre() != "" and p.etat != "repos" and p.obeit():
			out[Monde.GENRES[p.genre()].res] += 1
	return out


## Ce que fait une personne, en clair.
func activite(p: Personne) -> String:
	if p.equipe != "" and p.etat != "marche":
		return village.equipes.activite(p)
	if p.ordre.get("type", "") == "tirer":
		return "Va prendre la charrette"
	if tire(p) and p.etat in ["marche", "vers", "repos"]:
		return "Tire la charrette" if p.etat != "repos" else "Tient la charrette"
	match p.etat:
		"repos": return "Sans ouvrage" if p.arme == "" else "Monte la garde"
		"marche": return "En marche" if not p.ordre.get("garde", false) else ("Rejoint la réserve" if p.ordre.has("appel") else "Reprend son poste")
		"combat":
			if p.ordre.type == "assaillir":
				return "Abat un mur du repaire" if p.vitesse < 0.1 else "Monte à l'assaut du repaire"
			return "Combat un pillard" if p.vitesse < 0.1 else "Va vers un pillard"
		"chasse": return "Chasse la chèvre" if p.ordre.get("espece", "") == "chevre" else "Chasse le cerf"
		"capture": return "Capture une chèvre"
		"mene": return "Mène une chèvre à l'enclos"
		"accoste", "debarque": return "Ramène le bateau"
		"retour": return "Rapporte sa charge" if p.charge > 0 else "Rentre " + ("à la " if village.age >= 3 else "au ") + village.lieu()
	if p.ordre.type in Zones.GESTES:
		return village.zones.activite(p)
	if p.ordre.type == "abriter":
		return "À l'abri %s" % village.chateaux.du() if p.etat == "travail" else "Court s'abriter " + village.chateaux.au()
	if p.bat() >= 0 and p.ordre.type != "deposer":
		var b: Dictionary = village.batiments.get(p.bat(), {})
		match p.ordre.type:
			"batir": return ("Bâtit : %s" if p.etat == "travail" else "Va bâtir : %s") % str(village.infos(b).nom).to_lower() if not b.is_empty() else ""
			"elever": return "Soigne les bêtes" if p.etat == "travail" else "Va " + ("à la ferme" if village.forme("ferme").nom.begins_with("Ferme") else "à l'enclos")
			"chariot": return "Ramène le chariot" if p.chariot else "Va prendre un chariot"
			"fabriquer":
				var quoi: String = b.get("type", "")
				if not b.is_empty() and village.grand(b) and not Age6.EXTRAIT.has(quoi):
					quoi = "usine" if village.vapeur.haut_fourneau(b) else "manufacture"
				var dit: Array = OUVRAGES.get(quoi, OUVRAGES.tissage)
				if p.etat != "travail":
					return dit[0]
				return "Attend " + village.manque_atelier(b) if p.temps >= 1.0 and not b.is_empty() else dit[1]
			"cultiver":
				if p.etat != "travail" or b.is_empty():
					return "Va au champ"
				return {"preparer": "Prépare le champ", "pousse": "Attend la récolte", "mure": "Récolte le grain"}[b.phase]
	if p.genre() == "poisson" and (p.bateau > 0 or p.embarque > 0):
		return "Va prendre un bateau" if p.bateau == 0 else ("Pêche en bateau" if p.etat == "travail" else "Va pêcher en bateau")
	return {"arbre": "Coupe du bois", "baies": "Cueille des baies", "pierre": "Extrait du minerai de fer" if Village.fer else "Ramasse de la pierre", "poisson": "Pêche",
		"viande": "Prend la viande"}.get(p.genre(), "") if p.etat == "travail" else {"arbre": "Va couper du bois", "baies": "Va cueillir des baies",
		"pierre": "Va extraire du minerai" if Village.fer else "Va ramasser de la pierre", "poisson": "Va pêcher", "viande": "Va chercher la viande"}.get(p.genre(), "")


# --- Sauvegarde --------------------------------------------------------------------------

static func _ecrire_ordre(o: Dictionary) -> Dictionary:
	var d := o.duplicate(true)
	for k in ["pos", "depuis", "poste"]:
		if d.has(k):
			d[k] = [d[k].x, d[k].y]
	if d.has("reprendre"):
		d.reprendre = _ecrire_ordre(d.reprendre)
	return d


## Relu du fichier : les nombres entiers y sont devenus des décimaux.
static func _lire_ordre(d: Dictionary) -> Dictionary:
	var o := d.duplicate(true)
	for k in ["g", "a", "b", "r", "m", "i", "vers", "coins"]:
		if o.has(k):
			o[k] = int(o[k])
	for k in ["pos", "depuis", "poste"]:
		if o.has(k):
			o[k] = Vector2(o[k][0], o[k][1])
	if o.has("reprendre"):
		o.reprendre = _lire_ordre(o.reprendre)
	return o


## Partait bâtir elle-même sur une parcelle nue : les zones le font seules depuis.
static func _d_avant(o: Dictionary) -> bool:
	return o.get("type", "") == "installer" and not o.has("b")


func ecrire() -> Dictionary:
	var liste := []
	for p in gens:
		liste.append({"n": p.n, "nom": p.nom, "femme": p.femme, "ancetre": p.ancetre, "pos": [p.pos.x, p.pos.y], "cap": p.cap, "charge": p.charge, "porte": p.porte, "vie": snappedf(p.vie, 0.01),
			"habitant": p.habitant, "poste": p.poste, "prete": p.prete, "oisif": p.oisif, "gagne": p.gagne, "salaire": p.salaire, "compte": p.compte, "forme": p.forme, "rappel": _ecrire_ordre(p.rappel),
			"equipe": p.equipe, "depart": p.depart, "garde": [p.garde.x, p.garde.y] if p.garde != Vector2.INF else [], "ronde": p.ronde, "bord": p.bord,
			"arme": p.arme, "formation": p.formation, "renfort": p.renfort, "chariot": p.chariot, "bateau": p.bateau, "quai": [p.quai.x, p.quai.y],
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
		p.vie = float(e.vie)
		p.arme = str(e.get("arme", ""))
		p.formation = str(e.get("formation", ""))
		p.renfort = bool(e.get("renfort", false))
		p.habitant = int(e.get("habitant", 0))   # absents avant la version 10
		p.poste = int(e.get("poste", 0))
		for k in ["prete", "oisif", "gagne", "salaire", "compte"]:
			p.set(k, float(e.get(k, 0.0)))
		p.forme = bool(e.get("forme", false))   # absent avant la version 22
		p.rappel = _lire_ordre(e.get("rappel", {}))   # absent avant la version 23
		p.equipe = str(e.get("equipe", ""))   # absents avant la version 24
		p.depart = int(e.get("depart", 0))
		if not (e.get("garde", []) as Array).is_empty():
			p.garde = Vector2(e.garde[0], e.garde[1])
		p.ronde = bool(e.get("ronde", false))
		p.bord = float(e.get("bord", 0.0))
		p.chariot = bool(e.get("chariot", false))
		p.bateau = int(e.get("bateau", 0))
		var quai_: Array = e.get("quai", [0.0, 0.0])
		p.quai = Vector2(quai_[0], quai_[1])
		p.file.assign((e.file as Array).map(_lire_ordre).filter(func(o): return not _d_avant(o)))
		gens.append(p)
		_numero = maxi(_numero, p.n + 1)
		if _d_avant(e.ordre):
			for r in e.ordre.get("prix", {}):   # les matériaux qu'elle portait reviennent
				d.stock[r] = int(d.stock.get(r, 0)) + int(e.ordre.prix[r])
		elif not (e.ordre as Dictionary).is_empty():
			reprendre(p, _lire_ordre(e.ordre))
	for k in stock:
		stock[k] = int(d.stock.get(k, 0))
