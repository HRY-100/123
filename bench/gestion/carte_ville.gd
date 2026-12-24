extends "res://bench/gestion/vivante.gd"
## Gestion de la ville en Carte vivante : seize informations qui se voient sur le plan, trois qui n'ont
## pas de lieu. Chaque chiffre mène à son explication, chaque problème à sa solution ; la recherche
## trouve tout le reste. Contient aussi la fenêtre (fenetres.gd) et les épingles de l'écran de jeu.

const Preferences := preload("res://bench/ui/preferences.gd")
const Blocs := preload("res://bench/gestion/blocs.gd")
const Bloc := preload("res://bench/gestion/bloc.gd")
const Plan := preload("res://bench/gestion/plan.gd")
const Fenetres := preload("res://bench/gestion/fenetres.gd")

const GROUPES := [["Habitants", ["moral", "effort"]], ["Réseaux", ["elec", "eau", "dechets", "egouts"]], ["Sécurité", ["crime", "police", "pompiers"]],
	["Santé et école", ["sante", "pollution", "ecole"]], ["Travail et trajets", ["chomage", "entreprises", "trajet", "bus"]], ["Sans lieu", ["priorites", "argent", "opinion"]]]
## Lignes sans lieu : [nom, icône, thème (chiffres.gd), blocs, dossiers détaillés].
const VOLETS := {
	"priorites": ["À régler en premier", "check", "", ["priorites", "nouvelles", "decisions"], [6]],
	"argent": ["Argent et réglages", "argent", "argent", ["caisse", "budget", "mairie"], [5, 1]],
	"opinion": ["Opinion et moral", "groupe", "habitants", ["causes", "opinion", "dimensions"], [2, 4]],
}
const DU_QUARTIER := ["elec", "eau", "dechets", "egouts", "crime", "chomage"]
const PERIODES := [[7, "7 jours"], [30, "30 jours"], [360, "Tout"]]
const EPINGLES_MAX := 3
const LISTE_MAX := 40      # bâtiments montrés dans un quartier

## Ce que la recherche trouve en plus des chiffres et des constructions : [nom, mots, icône, où].
const COMMANDES := [
	["Régler les impôts et les budgets", "taxe taux fiscalité services police école entretien baisser augmenter", "regler", "regler"],
	["Emprunter", "crédit banque argent prêt dette", "argent", "emprunt"],
	["Dossier Économie et emploi", "entreprises travail chômage salaires", "folder", "dossier:1"],
	["Dossier Logement et social", "loyer ménages expulsion sans-abri foyer social", "folder", "dossier:2"],
	["Dossier Mobilité", "bus trafic stationnement parking lignes voitures", "folder", "dossier:3"],
	["Dossier Cadre de vie", "secours pollution bruit climat santé éclairage", "folder", "dossier:4"],
	["Dossier Budget et politique", "emprunts politiques élections consultation pétition crise tutelle conseil municipal vote", "folder", "dossier:5"],
	["Liste des bâtiments", "immeubles chercher abandonnés chantier niveau quartier", "liste", "dossier:6"],
]

var gestion
var game
var lieux                   # memoire_lieux.gd
var epingles: Array = ["moral", "caisse"]
var fen: Fenetres
var _q := {}                # valeurs d'aujourd'hui par quartier (plan.gd par_quartier), refaites à chaque mise à jour


func _init(ge, chiffres) -> void:
	gestion = ge
	game = ge.game
	lieux = ge.lieux
	super(chiffres, game._fx)
	calque = "moral"
	_charger()
	cle = calque


func batir() -> void:
	super()
	fen = Fenetres.new(self)
	add_child(fen)
	move_child(_message, -1)
	montrer()


func brique(p: Dictionary) -> Control:
	return Bloc.new(self, p.forme, "m") if p.t == "bloc" else super(p)


func montrer(sens := 0) -> void:
	_q = {}
	super(sens)
	fen.maj()


func rafraichir(tout := true) -> void:
	_q = {}
	super(tout)
	fen.maj()


# --- Ce que l'écran montre ----------------------------------------------------------------

func groupes() -> Array:
	return GROUPES


func a_un_lieu(k: String) -> bool:
	return Plan.CALQUES.has(k)


func ligne(k: String) -> Dictionary:
	if VOLETS.has(k):
		var d := {"nom": VOLETS[k][0].get_slice(" en premier", 0), "ic": VOLETS[k][1]}
		if k == "priorites" and vu < 0:
			var p: Array = ch.problemes()
			d.val = ch.nb(p.size())
			d.st = p.map(func(x): return x.sev).max() if not p.is_empty() else 0
		return d
	var c: Array = Plan.CALQUES[k]
	return {"nom": c[0].get_slice(" vers", 0), "ic": c[6], "val": ch.ecrire(ch.F[c[2]][2], ch.avant(c[2], recul())), "st": ch.statut(c[2], recul())}


func nouveau_plan() -> Relief:
	return Plan.new(ch)


func objet_du_plan(o: int) -> int:
	return plan.batiment(o)


## Valeurs par quartier du jour montré.
func valeurs(k: String) -> PackedFloat32Array:
	if vu >= 0:
		return lieux.lire(vu, k)
	if _q.is_empty():
		_q = Plan.par_quartier(game, gestion.loyers())
	return _q[k]


func etat_du_plan() -> Dictionary:
	var d := {"calque": calque, "quartier": quartier, "objet": objet}
	if vu >= 0:
		d.merge({"jour": vu, "valeurs": valeurs(calque), "bati": valeurs("bati"), "debout": lieux.debout.bind(vu)})
	return d


func legende() -> Array:
	return [Plan.CALQUES[calque][0], Plan.CALQUES[calque][1]]


func entete() -> Dictionary:
	return {"ic": "planete", "nom": game._city_name, "date": "%s · %s" % [game.MILESTONES[game._milestone][0], game._date_text()]}


func reserves() -> Array:
	return [["argent", ch.ecrire("e" if game._money < 1e7 else "ec", game._money), "Argent en caisse", choisir.bind("argent")]]


func peut_chercher() -> bool:
	return true


func chercher() -> void:
	ouvrir("cherche")


func vitesses() -> Array:
	return [[0.0, "", "Pause"], [1.0, "×1", "Vitesse normale"], [2.0, "×2", "Deux fois plus vite"], [4.0, "×4", "Quatre fois plus vite"]]


func vitesse() -> float:
	return game._sim_speed


func choisir_vitesse(v: float) -> void:
	gestion.vitesse(v)


func quitter() -> void:
	gestion.close()


func suivi() -> Dictionary:
	var v: PackedFloat32Array = ch.serie("moral")
	var premier: int = lieux.premier()
	return {"titre": "Moral, jour après jour", "v": v, "premier": ch.aujourd_hui() if premier < 0 else premier,
		"actes": ch.actes().map(func(a): return [a[0], ch.ICONES.get(a[1], "plus"), "%s%s" % [ch.nom_acte(a[1]), " × %d" % a[2] if a[2] > 1 else ""]])}


# --- Le volet ------------------------------------------------------------------------------

func detail() -> Array:
	if objet >= 0 and game._bld.has(objet):
		return ["b%d" % objet, _batiment(objet)]
	objet = -1
	if quartier >= 0:
		return ["q%d %d" % [quartier, vu], _quartier()]
	if VOLETS.has(cle):
		return [cle, _sans_lieu(cle)]
	return ["%s %d" % [calque, vu], _information()]


static func _titre(x: String) -> Dictionary:
	return {"t": "phrase", "forme": "titre", "x": x}


static func _phrase(x: String) -> Dictionary:
	return {"t": "phrase", "x": x}


func _grand(id: String) -> Dictionary:
	var e: Array = ch.ecart(id)
	return {"t": "grand", "v": ch.avant(id, recul()), "f": ch.F[id][2], "st": ch.statut(id, recul()), "ec": [e[2], e[1], e[0]] if vu < 0 else ["ce jour-là", 0, 0.0]}


func _information() -> Array:
	var c: Array = Plan.CALQUES[calque]
	var f: Array = ch.F[c[2]]
	var p: Dictionary = {} if vu >= 0 else _probleme(c[2])
	var o := [{"t": "tete", "ic": c[6], "nom": c[0], "sous": f[1] if f[1] != c[0] else ""}, _grand(c[2]), _phrase(p.pourquoi if not p.is_empty() else f[6].replace(" %", "\u00a0%")),
		Blocs._courbe(self, [[f[1], c[2]]], 130.0, {"cible": f[3][0], "ciblet": f[5]} if not (f[3] as Array).is_empty() and float(f[3][0]) != 0.0 else {}),
		_titre("Quartiers les moins bien lotis" if c[7] == "bas" else "Quartiers les plus touchés"), _pires()]
	if not p.is_empty():
		o.append({"t": "faire", "x": p.effet, "l": _actions(p)})
	o.append({"t": "lien", "x": "Comprendre ce chiffre", "a": aller_fait.bind(c[2])})
	if c[3] > 0:
		o.append({"t": "lien", "x": "Voir dans la ville", "a": gestion._view.bind(c[3])})
	return o


## Le problème que cette information montre, s'il y en a un.
func _probleme(fait: String) -> Dictionary:
	var l: Array = ch.problemes().filter(func(p): return p.fait == fait)
	if l.is_empty():
		l = ch.problemes().filter(func(p): return p.calque == calque and p.id != "argent" and calque != "moral")
	return {} if l.is_empty() else l[0]


## Boutons qui règlent un problème, le plus utile d'abord : [nom, prix, icône, action].
func _actions(p: Dictionary) -> Array:
	var T = game.Tool
	var o := []
	if p.id == "emploi":
		o = [["Zoner des commerces", "", "shop", gestion._tool.bind(T.COM)], ["Zoner des bureaux", "", "office", gestion._tool.bind(T.OFF)], ["Tracer une ligne de bus", "", "bus", gestion._tool.bind(T.BUSLINE)]]
	elif (p.act as Callable).is_valid():
		o = [[p.bouton, "", "", p.act]]
	elif ch.SOLUTIONS.has(p.sol):
		var s: Array = ch.SOLUTIONS[p.sol]
		o = [["Construire " + s[1], ch.ecrire("e", game.SVC[s[0]].cost), "target", gestion._tool.bind(game.outil_de(s[0]), s[0])]]
	if p.pos != null:
		o.append(["Aller voir un bâtiment touché", "", "search", gestion._look.bind(p.pos)])
	return o


## Les cinq quartiers où cette information est la moins bonne.
func _pires() -> Dictionary:
	var c: Array = Plan.CALQUES[calque]
	var v := valeurs(calque)
	var l := []
	for q in v.size():
		if not is_nan(v[q]) and (c[7] == "bas" or v[q] >= 0.5):
			l.append([v[q], q])
	l.sort_custom(func(a, b): return a[0] < b[0] if c[7] == "bas" else a[0] > b[0])
	l = l.slice(0, 5)
	if l.is_empty():
		return {"t": "note", "x": "Aucun quartier touché." if not v.is_empty() else "Ce jour n'a pas été gardé quartier par quartier."}
	var mx := maxf(l.map(func(x): return x[0]).max(), 80.0 if c[7] == "bas" else 0.001)
	return {"t": "lignes", "genre": "barre", "h": 42, "l": l.map(func(x): return {"k": x[1], "nom": "Quartier " + game._quarter_name(x[1]), "val": _ecrire(calque, x[0]), "part": x[0] / mx,
		"coul": Briques.SERIES[0] if c[7] == "bas" else Briques.SERIES[1], "a": voir_quartier.bind(x[1])})}


func _ecrire(k: String, v: float) -> String:
	return ch.ecrire("b" if Plan.RESEAUX.has(k) else ("m" if k == "trajet" else "p"), v)


func _quartier() -> Array:
	var n := valeurs("bati")
	var m := valeurs("moral")
	var sous := _petit_nom(quartier)
	if quartier < n.size():
		sous += " · " + ch.ecrire("b", n[quartier])
	var o := [{"t": "tete", "retour": reculer, "nom": "Quartier " + game._quarter_name(quartier), "sous": sous}]
	if n.is_empty():
		return o + [{"t": "note", "x": "Ce jour n'a pas été gardé quartier par quartier."}]
	if not is_nan(m[quartier]):
		o.append({"t": "grand", "v": m[quartier], "f": "p", "st": -1, "ec": ["de satisfaction ; ville : %s" % ch.ecrire("p", ch.avant("moral", recul())), 0, 0.0]})
	var l := []
	for k in DU_QUARTIER + ([] if calque in DU_QUARTIER or calque == "moral" else [calque]):
		var c: Array = Plan.CALQUES[k]
		var x: float = valeurs(k)[quartier]
		var d := {"k": k, "nom": c[0].get_slice(" vers", 0), "ic": c[6], "choisie": k == calque, "a": colorer.bind(k), "val": "—"}
		if not is_nan(x):
			d.val = _ecrire(k, x) if not Plan.RESEAUX.has(k) else ("%s pas servi%s" % [ch.nb(x), "s" if x > 1.0 else ""] if x > 0.0 else "tous servis")
			d.st = 2 if (x < c[8] if c[7] == "bas" else x >= c[8]) else 0
		l.append(d)
	o.append({"t": "lignes", "genre": "info", "l": l})
	if vu >= 0:
		return o + [{"t": "note", "x": "Le détail de chaque bâtiment n'est gardé que pour aujourd'hui."}]
	o.append(_titre("Du plus mécontent au plus content"))
	var bs := []
	for id in game._bld:
		var b: Dictionary = game._bld[id]
		if (int(b.z) >> 3) * plan.par_cote + (int(b.x) >> 3) == quartier:
			bs.append([2.0 if int(b.kind) >= 10 else float(b.sat), id])
	bs.sort()
	o.append({"t": "lignes", "genre": "effet", "l": bs.slice(0, LISTE_MAX).map(func(x):
		var b: Dictionary = game._bld[x[1]]
		var service := int(b.kind) >= 10
		var maux: Array = gestion._b_issues(b)
		return {"k": x[1], "nom": gestion._b_label(b), "ic": ch.ICONES.get(int(b.kind), "home"), "note": "Service de la ville" if service and maux.is_empty() else ("Rien à régler" if maux.is_empty() else ch._maj(", ".join(maux))),
			"val": "" if service else ch.ecrire("p", float(b.sat) * 100.0), "a": voir_objet.bind(x[1])})})
	if bs.size() > LISTE_MAX:
		o.append({"t": "note", "x": "Et %d autres." % (bs.size() - LISTE_MAX)})
	return o


func _petit_nom(q: int) -> String:
	return ch._maj(game._missions.district_name(q % plan.par_cote, int(q / float(plan.par_cote)))) if game._missions else ""


func _batiment(id: int) -> Array:
	var b: Dictionary = game._bld[id]
	var k := int(b.kind)
	var i := int(b.z) * int(game.N) + int(b.x)
	var o := [{"t": "tete", "retour": reculer, "nom": gestion._b_label(b), "sous": "Quartier %s · %s" % [game._quarter_name(quartier), _petit_nom(quartier)]}]
	var l := []
	if k < 10:
		o.append({"t": "grand", "v": float(b.sat) * 100.0, "f": "p", "st": 0 if b.sat >= 0.55 else (1 if b.sat >= 0.35 else 2), "ec": ["de satisfaction", 0, 0.0]})
		for r in Plan.RESEAUX:
			var servi: bool = bool(b.get(Plan.RESEAUX[r], true)) or (r == "elec" and k == 5)
			l.append({"k": r, "nom": Plan.CALQUES[r][0], "ic": Plan.CALQUES[r][6], "val": "servi" if servi else "pas servi", "st": 0 if servi else 2})
		l.append({"k": "crime", "nom": "Délinquance", "ic": "alert", "val": ch.ecrire("p", game._crime[i] * 100.0), "st": 0 if game._crime[i] <= 0.25 else (1 if game._crime[i] <= 0.4 else 2)})
		if k == 1:
			var chomage := float(b.get("unemp", 0.0)) * 100.0
			var trajet := float(b.get("commute", 0.0))
			l.append({"k": "chomage", "nom": "Chômage", "ic": "travail", "val": ch.ecrire("p", chomage), "st": 0 if chomage <= 7.0 else (1 if chomage <= 12.0 else 2)})
			l.append({"k": "trajet", "nom": "Trajet", "ic": "walk", "val": ch.ecrire("m", trajet), "st": 0 if trajet <= 25.0 else (1 if trajet <= 40.0 else 2)})
	elif float(b.get("load", 0.0)) > 0.0:
		o.append({"t": "grand", "v": float(b.load) * 100.0, "f": "p", "st": 2 if float(b.load) > 1.0 else 0, "ec": ["de sa capacité utilisée", 0, 0.0]})
	var maux: Array = gestion._b_issues(b)
	o.append(_phrase(ch._maj(", ".join(maux)) + "." if not maux.is_empty() else "Rien à régler ici."))
	if not l.is_empty():
		o.append({"t": "lignes", "genre": "info", "l": l})
	return o + [{"t": "faire", "x": "", "l": [["Ouvrir sa fiche dans la ville", "", "target", gestion._open_building.bind(id)]]}]


func _sans_lieu(k: String) -> Array:
	var v: Array = VOLETS[k]
	var o := [{"t": "tete", "ic": v[1], "nom": v[0], "sous": "" if v[2] == "" else ch.THEMES[v[2]][3]}]
	if v[2] != "":
		o.append(_phrase(ch.reponse(v[2])))
	if k == "argent":
		o.append({"t": "faire", "x": "", "l": [["Régler impôts et budgets", "", "regler", aller_reglages], ["Emprunter", "", "argent", gestion._loan]]})
	for b in v[3]:
		o.append({"t": "bloc", "forme": b})
	for d in v[4]:
		o.append({"t": "lien", "x": "Liste des bâtiments" if d == 6 else "Dossier : " + gestion.TABS[d], "a": aller_dossier.bind(d)})
	return o


# --- Épingles -----------------------------------------------------------------------------

func epingler(id: String, bloc = null) -> void:
	if id in epingles:
		epingles.erase(id)
	else:
		epingles.append(id)
		if epingles.size() > EPINGLES_MAX:
			epingles.pop_front()
		if bloc and bloc.is_inside_tree():
			bloc.planter()
		dire("Épinglé : « %s » reste sur l'écran de jeu." % Blocs.NOMS[id][0])
	_garder()
	if batie > 0.0:
		for b in _volet.get_children():
			if b is Bloc:
				b.montrer_epingle()
	gestion.epingles.poser()


# --- Où mènent les clics ------------------------------------------------------------------

func choisir(k: String) -> void:
	super(k)
	_garder()


func colorer(k: String) -> void:
	super(k)
	_garder()


## o : numéro du bâtiment ; son quartier devient celui qu'on regarde.
func voir_objet(o: int) -> void:
	if game._bld.has(o):
		var b: Dictionary = game._bld[o]
		quartier = (int(b.z) >> 3) * plan.par_cote + (int(b.x) >> 3)
	super(o)


func choisir_periode(p: int) -> void:
	per = p
	_garder()
	rafraichir()


func ouvrir(genre: String, quoi: Variant = "", depuis := Rect2()) -> void:
	fen.montrer(genre, quoi, depuis)


func agrandir(id: String, depuis := Rect2()) -> void:
	if not gestion.visible_now():   # depuis un bloc épinglé sur la ville
		gestion.open("", id)
		return
	ouvrir("bloc", id, depuis)


func aller_fait(id: String) -> void:
	ouvrir("fait", id)


func aller_pb(id: String) -> void:
	var p: Dictionary = ch.probleme(id)
	if not p.is_empty() and p.bloc != "":
		agrandir(p.bloc)
	else:
		ouvrir("pb", id)


func aller_cause(id: String) -> void:
	if ch.CAUSE_PB.has(id):
		aller_pb(ch.CAUSE_PB[id])
	else:
		aller_fait(id)


func aller_dossier(i: int) -> void:
	gestion._set_tab(i)


func aller_batiments(filtre: int) -> void:
	gestion._bflt = filtre
	gestion._bq = ""
	gestion._set_tab(6)


func aller_reglages() -> void:
	ouvrir("regler")


## Le quartier, sur le plan.
func aller_quartier(q: int) -> void:
	if fen.visible:
		fen.fermer()
	voir_quartier(q)


## Une information, sur le plan.
func aller_calque(k: String) -> void:
	if fen.visible:
		fen.fermer()
	choisir(k)


func aller_commande(id: String) -> void:
	var x := id.split(":")
	match x[0]:
		"dossier": aller_dossier(int(x[1]))
		"poser": gestion._tool(game.outil_de(int(x[1])), int(x[1]))
		"bloc": agrandir(x[1])
		"carte": aller_calque(x[1])
		"regler": aller_reglages()
		"emprunt": gestion._loan()


func commandes() -> Array:
	var l := COMMANDES.duplicate()
	for k in Plan.CALQUES:
		l.append(["Sur la carte : " + Plan.CALQUES[k][0].to_lower(), "plan quartiers information colorer", "layers", "carte:" + k])
	for k in Blocs.NOMS:
		l.append([Blocs.NOMS[k][0], ch.THEMES[Blocs.NOMS[k][1]][0] + " bloc courbe", "gestion", "bloc:" + k])
	for k in game.DEFENSE:
		if int(game.SVC_UNLOCK.get(k, 0)) > game._milestone:
			continue   # pas encore débloqué
		var s: Dictionary = game.SVC[k]
		l.append(["Construire : %s (%s €)" % [s.full, game._fmt(int(s.cost))], "défense militaire armée soldats bâtiment", "defense", "poser:%d" % k])
	return l


# --- Réglages gardés ----------------------------------------------------------------------

func _charger() -> void:
	var c := ConfigFile.new()
	c.load(Preferences.chemin_gestion())
	per = int(c.get_value("gestion", "periode", per))
	var k = c.get_value("gestion", "calque", calque)
	calque = k if k is String and Plan.CALQUES.has(k) else "moral"
	k = c.get_value("gestion", "epingles", epingles)
	epingles = (k as Array).filter(func(x): return x is String and Blocs.NOMS.has(x)).slice(0, EPINGLES_MAX) if k is Array else []


func _garder() -> void:
	var c := ConfigFile.new()
	for x in [["periode", per], ["calque", calque], ["epingles", epingles]]:
		c.set_value("gestion", x[0], x[1])
	c.save(Preferences.chemin_gestion())
