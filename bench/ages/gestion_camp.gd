extends "res://bench/gestion/vivante.gd"
## Gestion du camp, en Carte vivante aux couleurs de l'âge : huit informations qui se voient sur le
## plan, et ce qui reste à rechercher et à remplir pour l'âge suivant. Ouvrir arrête le temps ; les boutons
## de l'en-tête le relancent sans quitter l'écran.

const PlanCamp := preload("res://bench/ages/plan_camp.gd")
const ChiffresCamp := preload("res://bench/ages/chiffres_camp.gd")
const Age := preload("res://bench/ages/age1.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")
const Age5 := preload("res://bench/ages/age5.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Fenetres := preload("res://bench/ages/fenetres.gd")
const Passage := preload("res://bench/ages/passage.gd")
const Monde := preload("res://bench/ages/monde.gd")
const Village := preload("res://bench/ages/village.gd")

const GROUPES := [["Personnes", ["ouvrage", "logement"]], ["Réserves", ["nourriture", "bois", "pierre"]], ["Travail", ["distance"]],
	["Élevage et cultures", ["betes", "champs"]], ["Habitants installés", ["zones"]], ["Sans lieu", ["evolutions", "passage"]]]
const VOLETS := {"evolutions": ["Évolutions", "evolutions"], "passage": ["Vers l'%s", "acquis"]}
## Ce que l'on bâtit pour améliorer chaque information, le plus utile d'abord.
const BATIR := {"logement": ["abri", "hutte"], "nourriture": ["garde_manger", "camp_peche"], "bois": ["reserve"], "pierre": ["reserve"], "distance": ["garde_manger", "reserve"],
	"betes": ["enclos", "ferme"], "champs": ["parcelles", "grenier"]}
const BATIR_II := {"logement": ["maison"], "nourriture": ["garde_manger", "camp_peche"], "bois": ["reserve", "stockage"], "pierre": ["reserve", "stockage"], "distance": ["stockage", "garde_manger", "reserve"],
	"betes": ["enclos", "ferme"], "champs": ["parcelles", "point_eau", "grenier"], "zones": ["grenier", "marche"]}
const BATIR_IV := {"champs": ["parcelles", "point_eau", "domaine", "grenier"]}   # le reste comme avant
const OBJETS := {"poterie": ["poterie", "Poteries"], "tissu": ["tissu", "Tissus"], "bien": ["bien", "Biens d'artisans"], "livre": ["livre", "Livres"], "or": ["or", "Or"]}   # n'apparaissent que s'il y en a
const RES := PlanCamp.RES
const REGARD := 1.0         # s entre deux mises à jour quand le temps passe

var camp
var voile: ColorRect
var _hote: Control          # voile et écran ; caché quand Gestion est fermée
var _pause_avant := false
var _lieux := {}            # valeurs d'aujourd'hui par lieu, refaites à chaque mise à jour
var _acc := 0.0
var _age := 0.0
var _sans_3d := false
var _signe := ""


func _init(c, effets) -> void:
	camp = c
	PlanCamp.nommer()
	super(ChiffresCamp.new(c), effets)
	cle = "ouvrage"
	calque = "ouvrage"
	_hote = Control.new()
	_hote.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hote.visible = false
	voile = ColorRect.new()
	voile.color = Color(Kit.FOND, 0.55)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hote.add_child(voile)
	_hote.add_child(self)
	_hote.resized.connect(_adapter)


func hote() -> Control:
	return _hote


## Fond de l'écran : celui de l'âge.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Kit.FOND)


func _exit_tree() -> void:
	_montrer_3d()


# --- Ouvrir et fermer -----------------------------------------------------------------------

func ouverte() -> bool:
	return _hote.visible


func ouvrir(k := "") -> void:
	if ouverte():
		return
	_pause_avant = camp.pause
	camp.pause = true
	PlanCamp.nommer()
	ch.nommer()
	Orbite.revenir(_hote)
	_hote.visible = true
	_age = 0.0
	vu = -1
	quartier = -1
	objet = -1
	if k != "":
		cle = k
		if a_un_lieu(k):
			calque = k
	_adapter(true)
	plan.cadrer()
	if not fx.reduce:
		voile.modulate.a = 0.0
		Orbite.voiler(voile, 1.0, 0.4)
		Orbite.ouvrir(self, get_global_rect, fx.origine(size * 0.5))


func quitter() -> void:
	fermer()


## vers_camp : on ferme pour agir sur le camp ; on plonge vers lui au lieu d'éclipser l'écran.
func fermer(vers_camp := false) -> void:
	if not ouverte():
		return
	_montrer_3d()
	if camp.pause:   # sinon le joueur a relancé le temps depuis Gestion : on garde sa vitesse
		camp.pause = _pause_avant
	if fx.reduce:
		_hote.visible = false
	elif vers_camp:
		Orbite.plonger(_hote, self, voile)
	else:
		Orbite.eclipser(_hote, self, get_global_rect, voile)


func _montrer_3d() -> void:
	if _sans_3d:
		_sans_3d = false
		get_viewport().disable_3d = false


func _adapter(tout := false) -> void:
	if not ouverte() or _hote.size.x < 10.0:
		return
	var e := clampf(minf(_hote.size.x / 1140.0, _hote.size.y / 640.0), 1.0, 1.4625)
	if absf(e - batie) > 0.001:
		Briques.e = e
		batir()
		plan.cadrer()
		tout = true
	if tout:
		Briques.e = batie
		montrer()


func _process(dt: float) -> void:
	super(dt)
	if not ouverte():
		return
	_age += dt
	if _age > 1.0 and not _sans_3d and not get_viewport().disable_3d:   # derrière cet écran, la carte graphique se repose
		_sans_3d = true
		get_viewport().disable_3d = true
	_acc += dt
	if _acc > REGARD:
		_acc = 0.0
		var s := "%.2f %s %s" % [camp._time, camp.gens.stock, camp.village.batiments.values().map(func(b): return b.file.size())]
		if s != _signe:
			_signe = s
			_lieux = {}
			rafraichir(false)


func montrer(sens := 0) -> void:
	_lieux = {}
	super(sens)


func _unhandled_key_input(ev: InputEvent) -> void:
	if not ouverte() or not (ev is InputEventKey and ev.pressed and not ev.echo):
		return
	match ev.keycode:
		KEY_ESCAPE:
			if not echap():
				fermer()
		KEY_G: fermer()
		KEY_P, KEY_PAUSE:
			camp.pause = not camp.pause
			montrer_temps()
		KEY_F1, KEY_F2, KEY_F3:
			camp.regler_vitesse(camp.VITESSES[ev.keycode - KEY_F1])
			montrer_temps()
		_: return
	get_viewport().set_input_as_handled()


# --- Mesures ----------------------------------------------------------------------------------

## Chemin d'une personne qui récolte : [mètres, là où elle récolte, le dépôt] ; vide sinon.
func trajet(p) -> Array:
	var v = camp.village
	if p.etat == "repos" or not p.ordre.get("type", "") in ["recolter", "cultiver", "elever"]:
		return []
	var de := Vector2.INF
	var genre: String = p.genre()
	if p.bat() >= 0 and v.batiments.has(p.bat()):
		de = v.batiments[p.bat()].pos
		genre = "grain" if p.ordre.type == "cultiver" else "lait"
	elif camp.monde.gisements.has(int(p.ordre.get("g", 0))):
		de = camp.monde.gisements[int(p.ordre.g)].pos
	if de == Vector2.INF or genre == "":
		return []
	var d: Array = v.depot(de, genre)
	return [maxf(0.0, de.distance_to(d[1])), de, d[1]]


## Moyenne des trajets ; 0 si personne ne récolte.
func distance_moyenne() -> float:
	var t := 0.0
	var n := 0
	for p in camp.gens.gens:
		var l := trajet(p)
		if not l.is_empty():
			t += l[0]
			n += 1
	return t / n if n > 0 else 0.0


## Chaque information, une valeur par lieu (NAN : rien à dire).
func par_lieu() -> Dictionary:
	var pl := plan as PlanCamp if plan else PlanCamp.new(camp)
	var n := pl.par_cote * pl.par_cote
	var o := {}
	for k in ["bati", "gens"] + PlanCamp.CALQUES.keys():
		var a := PackedFloat32Array()
		a.resize(n)
		a.fill(NAN)
		o[k] = a
	var plus := func(k: String, p: Vector2, x: float) -> void:
		var q := pl.quartier_en(p)
		if q >= 0:
			o[k][q] = x + (0.0 if is_nan(o[k][q]) else o[k][q])
	for b in camp.village.batiments.values():
		plus.call("bati", b.pos, 1.0)
		if camp.village.en_service(b) and int(camp.village.infos(b).loge) > 0:
			plus.call("logement", b.pos, float(camp.village.infos(b).loge))
		if Age3.LOGIS.has(b.type) and b.fini and b.membres > 0.0:
			plus.call("zones", b.pos, float(int(b.membres)))
		if camp.village.en_service(b) and b.type == "parcelles":
			plus.call("champs", b.pos, 1.0)
	for g in camp.monde.gisements.values():
		plus.call(Monde.GENRES[g.genre].res, g.pos, float(g.reste))
	for a in camp.monde.animaux:
		if a.mort:
			continue
		if a.espece == "cerf":
			plus.call("nourriture", a.pos, float(Monde.GENRES.viande.reste))
		if a.lieu > 0:
			plus.call("betes", a.pos, 1.0)
	var combien := {}
	for p in camp.gens.gens:
		plus.call("gens", p.pos, 1.0)
		if camp.gens.attend(p):
			plus.call("ouvrage", p.pos, 1.0)
		var l := trajet(p)
		if not l.is_empty():
			plus.call("distance", l[1], l[0])
			var q := pl.quartier_en(l[1])
			combien[q] = int(combien.get(q, 0)) + 1
	for q in combien:
		if q >= 0:
			o.distance[q] /= combien[q]
	if plan == null:
		pl.free()
	return o


func finir_jour(j: int) -> void:
	ch.finir_jour(j, par_lieu())


func valeurs(k: String) -> PackedFloat32Array:
	if vu >= 0:
		return ch.lieux.lire(vu, k)
	if _lieux.is_empty():
		_lieux = par_lieu()
	return _lieux[k]


# --- Ce que l'écran montre ----------------------------------------------------------------------

func groupes() -> Array:
	var l := GROUPES.map(func(g): return [g[0], g[1].filter(func(k): return (k != "passage" or Village.SUIVANT.has(camp.village.age)) and (k != "zones" or camp.village.age > 2))])
	return l.filter(func(g): return not g[1].is_empty())


func a_un_lieu(k: String) -> bool:
	return PlanCamp.CALQUES.has(k)


func ligne(k: String) -> Dictionary:
	if VOLETS.has(k):
		return {"nom": VOLETS[k][0].replace("%s", Village.SUIVANT.get(camp.village.age, "")), "ic": VOLETS[k][1], "val": "%s / %d" % [ch.nb(ch.avant(k, recul())), camp.village.evos().size() if k == "evolutions" else ch.passage_sur()]}
	var c: Dictionary = PlanCamp.CALQUES[k]
	var v: float = ch.avant(c.fait, recul())
	var st: int = ch.statut(c.fait, recul())
	if k == "nourriture" and vu < 0 and v >= camp.village.plafond():   # le reste est perdu
		st = 1
	if k == "distance" and v == 0.0:
		return {"nom": c.nom, "ic": c.ic, "val": "—"}
	return {"nom": c.nom, "ic": c.ic, "val": ch.ecrire(ch.F[c.fait][2], v), "st": st}


func nouveau_plan() -> Relief:
	return PlanCamp.new(camp)


func objet_du_plan(o: int) -> int:
	return plan.objet_en(o)


func etat_du_plan() -> Dictionary:
	var d := {"calque": calque, "quartier": quartier, "objet": objet, "lieux": _lieux_nommes()}
	if vu >= 0:
		d.merge({"jour": vu, "valeurs": valeurs(calque), "bati": ch.lieux.debout.bind(vu)})
	return d


## Lieux qui portent leur nom : là où il y a quelqu'un ou un bâtiment, et ceux de la liste du volet.
func _lieux_nommes() -> Array:
	var o := {}
	for k in ["bati", "gens"]:
		var v := valeurs(k)
		for q in v.size():
			if not is_nan(v[q]):
				o[q] = true
	for x in _classes():
		o[x[1]] = true
	if quartier >= 0:
		o[quartier] = true
	return o.keys()


func legende() -> Array:
	var c: Dictionary = PlanCamp.CALQUES[calque]
	if vu >= 0:
		return [c.nom, c.leg if calque == "distance" else []]
	var l: Array = c.leg.duplicate()
	if calque == "zones":
		l = camp.village.zones.types().map(func(t): return [ch._maj(str(Age3.ZONES[t].nom).trim_prefix("Zone ").trim_prefix("de ")), Age3.ZONES[t].couleur])
	if calque == "champs" and camp.village.sait("C1"):
		l.append(["Terre fertile", Color("#8fbf4d")])
	if camp.village.batiments.values().any(func(b): return b.fini and not camp.village.en_service(b)):
		l.append(["Sans route : inactif", Kit.MAUVAIS])
	return [c.nom, l]


func entete() -> Dictionary:
	return {"ic": camp.village.forme("tente").icone, "nom": ch._maj(camp.village.le_lieu()), "date": "Âge %s · %s · Jour %d, %d h" % [Kit.ROMAINS[Kit.age], Kit.NOMS[Kit.age], camp.jour(), int(camp.heure())]}


func reserves() -> Array:
	var o := []
	for k in RES:
		o.append([PlanCamp.CALQUES[k].ic, Kit.nombre(camp.gens.stock[RES[k]]), PlanCamp.CALQUES[k].nom, choisir.bind(k)])
	if camp.gens.stock.charbon > 0:
		o.append(["charbon", Kit.nombre(camp.gens.stock.charbon), "Charbon livré par contrat : il attend " + ("les mines de l'Âge VI" if camp.village.age < 6 else "la Machine à vapeur"), _voir_atelier.bind("charbon")])
	if camp.village.sait("6A5"):
		o.append(["petrole", Kit.nombre(camp.gens.stock.petrole), "Pétrole, pour les camions", _voir_atelier.bind("petrole")])
	# Dès trois sortes d'objets, ils tiennent en un seul bouton : l'en-tête n'a pas la place de tous.
	var faits := OBJETS.keys().filter(func(k): return k != "or" and camp.gens.stock[k] > 0)
	if faits.size() > 2:
		o.append([OBJETS[faits[0]][0], Kit.nombre(faits.reduce(func(n, k): return n + camp.gens.stock[k], 0)),
			"Objets d'artisans\n" + "\n".join(faits.map(func(k): return "%s : %s" % [OBJETS[k][1], Kit.nombre(camp.gens.stock[k])])), _voir_atelier.bind(faits[0])])
	for k in OBJETS:
		if camp.gens.stock[k] > 0 and (faits.size() < 3 or k == "or"):
			o.append([OBJETS[k][0], Kit.nombre(camp.gens.stock[k]), "Pièces" if k == "or" and camp.village.monnaie else OBJETS[k][1], _voir_atelier.bind(k)])
	o.append(["groupe", "%d / %d" % [camp.village.a_loger(), camp.village.logements()], "Personnes, et places pour dormir", choisir.bind("logement")])
	if ch.valeur("zones") > 0:
		o.append(["zone", Kit.nombre(int(ch.valeur("zones"))), "Habitants installés dans les zones", choisir.bind("zones")])
	return o


## L'atelier d'où vient cet objet ; pour l'or, le marché, ou l'atelier qui fait les échanges ; pour le charbon, la Bourse ;
## pour le pétrole, un puits, ou de même.
func _voir_atelier(objet: String) -> void:
	var v = camp.village
	for b in v.finis("puits") + v.finis("halle") if objet in ["charbon", "petrole"] else (v.finis("marche") if objet == "or" else []) + v.finis("poterie") + v.finis("tissage") + v.finis("echoppe") + v.finis("imprimerie") + v.finis("manufacture_tissus"):
		if objet == v.objet_de(b.type) or objet == "charbon" and b.type != "puits" or objet == "petrole" or objet == "or" and b.type in ["marche", "poterie", "tissage"]:
			voir_objet(b.n)
			return


func vitesses() -> Array:
	return [[0.0, "", "Arrêter le temps  ·  P"]] + camp.VITESSES.map(func(v): return [v, "×%d" % int(v), "Vitesse ×%d  ·  F%d" % [int(v), camp.VITESSES.find(v) + 1]])


func vitesse() -> float:
	return 0.0 if camp.pause else camp.vitesse


func choisir_vitesse(v: float) -> void:
	if v == 0.0:
		camp.pause = true
		_pause_avant = true
	else:
		camp.regler_vitesse(v)


func suivi() -> Dictionary:
	var premier: int = ch.lieux.premier()
	var res := calque if RES.has(calque) else "nourriture"
	return {"titre": "%s, jour après jour" % PlanCamp.CALQUES[res].nom, "v": ch.serie(res), "premier": ch.aujourd_hui() if premier < 0 else premier,
		"actes": ch.actes().map(func(a): return [a[0], camp.village.forme(a[1]).icone, "%s%s" % [ch.nom_acte(a[1]), " × %d" % a[2] if a[2] > 1 else ""]])}


# --- Le volet --------------------------------------------------------------------------------------

func detail() -> Array:
	if objet >= PlanCamp.PERSONNE:
		var p = camp.gens.personne(objet - PlanCamp.PERSONNE)
		if p != null:
			return ["p%d" % objet, _personne(p)]
	elif objet >= 0 and camp.village.batiments.has(objet):
		return ["b%d %s" % [objet, camp.village.en_service(camp.village.batiments[objet])], _batiment(camp.village.batiments[objet])]
	objet = -1
	if quartier >= 0:
		return ["q%d %d" % [quartier, vu], _lieu()]
	match cle:
		"evolutions": return [cle, _evolutions()]
		"passage": return [cle, _passage()]
	return ["%s %d" % [calque, vu], _information()]


static func _titre(x: String) -> Dictionary:
	return {"t": "phrase", "forme": "titre", "x": x}


static func _phrase(x: String) -> Dictionary:
	return {"t": "phrase", "x": x}


func _courbe(fait: String) -> Dictionary:
	var f: Array = ch.F[fait]
	var d := {"t": "courbe", "forme": "1", "h": 130.0, "per": per, "f": f[2], "s": [{"nom": f[1], "v": ch.serie(fait)}], "min": 0.0, "max": 1.0}
	if fait == "distance":
		d.merge({"cible": f[3][0], "ciblet": f[5]})
	return d


func _information() -> Array:
	var c: Dictionary = PlanCamp.CALQUES[calque]
	var f: Array = ch.F[c.fait]
	var e: Array = ch.ecart(c.fait)
	var o := [{"t": "tete", "ic": c.ic, "nom": c.nom, "sous": f[1]},
		{"t": "grand", "v": ch.avant(c.fait, recul()), "f": f[2], "st": int(ligne(calque).get("st", -1)), "ec": [e[2], e[1], e[0]] if vu < 0 else ["ce jour-là", 0, 0.0]},
		_phrase(_explication())]
	if ch.serie(c.fait).size() > 1:
		o.append(_courbe(c.fait))
	o.append_array([_titre(c.ou), _liste_lieux()])
	if vu < 0:
		var a := _actions()
		if a[0] != "" or not a[1].is_empty():
			o.append({"t": "faire", "x": a[0], "l": a[1]})
	return o


func _explication() -> String:
	var v = camp.village
	var l := [ch.F[PlanCamp.CALQUES[calque].fait][6]]
	if vu >= 0:
		return l[0]
	match calque:
		"nourriture", "bois", "pierre":
			var n: int = camp.gens.a_la_tache()[RES[calque]]
			l.append("%s. Rapporté aujourd'hui : %d%s." % ["Personne n'y travaille" if n == 0 else _n(n, "personne") + (" y travaille" if n == 1 else " y travaillent"),
				ch.rapporte[RES[calque]], " ; hier : %d" % ch.hier[RES[calque]] if ch.hier.has(RES[calque]) else ""])
			if calque == "nourriture":
				l.append("%s sait en garder %d%s." % [ch._maj(v.le_lieu()), v.plafond(), " : le reste est perdu" if camp.gens.stock[RES.nourriture] >= v.plafond() else ""])
			for res in v.contrats.signes.filter(func(r): return v.contrats.compteur(r) == RES[calque]):
				l.append("Un contrat en apporte %d chaque jour, contre %s pièces." % [v.contrats.combien(), Village.milliers(v.contrats.prix(res))])
			if calque == "bois" and v.sait("6A1"):
				l.append("Les mines en ont tiré %s aujourd'hui ; les machines en ont brûlé %s." % [Village.milliers(v.vapeur.extraits.charbon[-1]), Village.milliers(v.vapeur.brules[-1])])
		"logement":
			var armes: int = camp.gens.combattants().size()
			l.append("%s%s, %d places." % [_n(v.a_loger(), "personne"), " dont " + _n(armes, "combattant") if armes > 0 else "", v.logements()])
			if v.cite.domaines() > 0:
				l.append("Les villages nourrissent et logent %d habitants de plus." % v.cite.domaines())
			if v.cite.percoit():
				l.append("L'impôt rapporte %d pièces par jour." % roundi(v.cite.impots()))
			if v.contrats.par_jour() > 0:
				l.append("Les contrats %s coûtent %s pièces par jour." % [v.de_la_halle(), Village.milliers(v.contrats.par_jour())])
			if v.royaume.du > 0:
				l.append("La banque attend encore %s pièces, %d par jour." % [Village.milliers(v.royaume.du), v.royaume.par_jour()])
		"zones":
			for type in v.zones.types():
				var z: Dictionary = Age3.ZONES[type]
				if v.zones.attend(type) != "":
					l.append("%s : pas encore ouverte. %s." % [z.nom, v.zones.attend(type)])
					continue
				var d: Dictionary = v.zones.bilan(type)
				l.append("%s : %s, %s." % [z.nom, _n(d.habitants, "habitant"), "plus de place pour bâtir" if d.libres == 0 else "encore %s à venir" % _n(d.libres, "bâtiment")])
				if d.attendent > 0:
					l.append("%s quelqu'un." % (_n(d.attendent, "bâtiment") + (" attend" if d.attendent == 1 else " attendent")))
				if d.affames > 0:
					l.append("%s faim." % ("1 famille a" if d.affames == 1 else "%d familles ont" % d.affames))
				if type == "commerciale" and d.maisons > 0:
					l.append(camp.hud._ventes(v.commerce.par_jour()) + ".")
				if type == "industrielle" and d.maisons > 0:
					l.append(camp.hud._biens().replace("\n", ". ") + ".")
				if type == "bureaux" and d.maisons > 0:
					l.append(camp.hud._services().replace("\n", ". ") + ".")
			if v.age >= 6:
				l.append_array(_en_ville())
			if v.zones.familles() + camp.gens.chez_eux() > 0:
				l.append("Le marché a %s nourriture pour eux." % Village.milliers(int(v.zones.vivres)))
				if v.age >= 5 and v.zones.nourris() >= 0:
					l.append("Les récoltes nourrissent %s ; il en faudra pour %d quand toutes les familles seront au complet." % [_n(v.zones.nourris(), "habitant"), v.zones.bouches()])
				if v.zones.achats != [0, 0]:
					l.append("Le marché a acheté %s nourriture à votre réserve hier, %s aujourd'hui : %d pièces les %d." % [Village.milliers(v.zones.achats[0]), Village.milliers(v.zones.achats[1]), int(Age3.VALEUR), Age3.LOT])
		"betes":
			if not v.sait_capturer():
				l.append("Pour l'instant, %s ne sait que chasser." % v.le_lieu())
		"champs":
			if v.verrou("parcelles") != "":
				l.append("Pour l'instant, %s ne sait que cueillir." % v.le_lieu())
	return " ".join(l)


## Les urgences en cours, ce que les équipes ont réglé, et les rues sales.
func _en_ville() -> Array:
	var eq = camp.village.equipes
	var l: Array = eq.incidents.map(func(i): return "%s en ce moment, %s." % [Age6.INCIDENTS[i.genre].nom, "une équipe y va" if not eq.y_vont(i).is_empty() else "et personne n'y va"])
	var regles: int = eq.bilans.values().reduce(func(n, b): return n + b[0], 0)
	var manques: int = eq.bilans.values().reduce(func(n, b): return n + b[1], 0)
	if regles + manques > 0:
		l.append("Vos équipes ont réglé %s sur %d." % [_n(regles, "urgence"), regles + manques])
	var sales: int = eq._habites().filter(eq.sale).size()
	if sales > 0:
		l.append("Les ordures s'entassent devant %s : il faut plus d'éboueurs." % ("1 porte" if sales == 1 else "%d portes" % sales))
	return l


## Lieux de l'information choisie, dans l'ordre où les lire : [valeur, lieu].
func _classes() -> Array:
	var v := valeurs(calque)
	var l := []
	for q in v.size():
		if not is_nan(v[q]) and v[q] > 0.0:
			l.append([v[q], q])
	if RES.has(calque):   # une ressource : les lieux les plus proches de la tente
		var pl := plan as PlanCamp
		l.sort_custom(func(a, b): return pl._ou(a[1])[2] < pl._ou(b[1])[2])
	else:
		l.sort_custom(func(a, b): return a[0] > b[0])
	return l.slice(0, 5)


func _liste_lieux() -> Dictionary:
	var l := _classes()
	if l.is_empty():
		return {"t": "note", "x": "Nulle part pour l'instant." if vu < 0 else "Nulle part ce jour-là."}
	var pl := plan as PlanCamp
	var mx: float = l.map(func(x): return x[0]).max()
	return {"t": "lignes", "genre": "barre", "h": 42, "l": l.map(func(x): return {"k": x[1], "nom": pl.nom_lieu(x[1]), "val": ch.ecrire(PlanCamp.CALQUES[calque].f, x[0]),
		"part": x[0] / maxf(mx, 0.001), "coul": Briques.SERIES[1] if calque in ["ouvrage", "distance"] else Briques.SERIES[0], "a": voir_quartier.bind(x[1])})}


## [phrase, boutons] : ce que l'on peut faire pour l'information choisie.
func _actions() -> Array:
	var v = camp.village
	if calque == "ouvrage":
		if camp.gens.sans_ouvrage().is_empty():
			return ["", []]
		return ["Choisissez-les, puis clic droit sur un arbre, un buisson, une pierre ou l'eau.", [["Choisir les personnes sans ouvrage", "", "oisif", _choisir_oisifs]]]
	var boutons := []
	var dit := ""
	var ouvertes: Array = v.zones.types().filter(func(t): return v.zones.attend(t) == "")
	if calque == "zones" and not ouvertes.is_empty():
		return ["Tracez une zone le long d'une route : ses bâtiments poussent seuls, et les personnes sans ouvrage s'y installent. Un clic droit y envoie qui vous voulez.",
			ouvertes.map(func(t): return ["Tracer : " + str(Age3.ZONES[t].nom).to_lower(), "", Age3.ZONES[t].icone, _tracer.bind("zone_" + t)])]
	var types: Array = BATIR_IV[calque] if v.age > 3 and BATIR_IV.has(calque) else (BATIR if v.age == 1 else BATIR_II)[calque]
	for t in types:
		if v.verrou(t) != "":
			if dit == "" and boutons.is_empty():
				dit = "%s : il faut d'abord %s." % [v.forme(t).nom, ", ".join(v.manque(t).map(v.nom))]
			continue
		var prix: Dictionary = v.prix_bat(t)
		if boutons.is_empty():
			dit = "%s : %s." % [v.forme(t).nom, str(v.forme(t).sert).left(1).to_lower() + str(v.forme(t).sert).substr(1)]
			if v.manque_pour(prix) != "":
				dit += " " + v.manque_pour(prix)
		if v.manque_pour(prix) == "":
			boutons.append(["Bâtir : " + str(v.forme(t).court).to_lower(), _prix(prix), v.forme(t).icone, _batir.bind(t)])
	if boutons.is_empty() and v.verrou(types[0]) != "":
		boutons.append(["Voir les évolutions", "", "evolutions", choisir.bind("evolutions")])
	return [dit, boutons]


## « 3 personnes », sans coupure entre le nombre et le mot.
static func _n(n: int, mot: String) -> String:
	return "%d\u00a0%s%s" % [n, mot, "s" if n > 1 else ""]


static func _prix(p: Dictionary) -> String:
	return ", ".join(p.keys().map(func(r): return "%s\u00a0%s" % [Village.milliers(p[r]), Village.nom_res(r, p[r])]))


func _choisir_oisifs() -> void:
	fermer(true)
	camp.commandes.oisif(true)
	camp.commandes.centrer_choix()


## Ferme Gestion ; le bâtiment suit la souris. Il faut des bras : à défaut de personnes choisies, celles qui attendent, sinon deux.
func _batir(type: String) -> void:
	fermer(true)
	var qui: Array = camp.commandes.choix
	if qui.is_empty():
		qui = camp.gens.sans_ouvrage()
		if qui.is_empty():
			qui = camp.gens.gens.slice(0, 2)
		camp.commandes.choisir(qui)
	camp.commandes.preparer(type)


## Ferme Gestion avec cet outil de zone en main.
func _tracer(geste: String) -> void:
	fermer(true)
	camp.commandes.tracer_des_routes(true, geste)


func _lieu() -> Array:
	var pl := plan as PlanCamp
	var bati := valeurs("bati")
	var gens := valeurs("gens")
	var o := [{"t": "tete", "retour": reculer, "nom": pl.nom_lieu(quartier), "sous": _compte(bati, "bâtiment") + " · " + _compte(gens, "personne")}]
	if bati.is_empty():
		return o + [{"t": "note", "x": "Ce jour n'a pas été gardé lieu par lieu."}]
	var l := []
	for k in ["nourriture", "bois", "pierre", "distance", "logement", "zones", "betes", "champs"]:
		var x: float = valeurs(k)[quartier]
		if is_nan(x):
			continue
		var c: Dictionary = PlanCamp.CALQUES[k]
		var d := {"k": k, "nom": {"logement": "Couchages", "distance": "Chemin du dépôt", "zones": "Habitants installés"}.get(k, c.nom), "ic": c.ic, "val": ch.ecrire(c.f, x), "choisie": k == calque, "a": colorer.bind(k)}
		if k == "distance":
			d.st = 0 if x <= 30.0 else (1 if x <= 45.0 else 2)
		l.append(d)
	if l.is_empty():
		o.append({"t": "note", "x": "Rien à récolter ici."})
	else:
		o.append({"t": "lignes", "genre": "info", "l": l})
	if vu >= 0:
		return o + [{"t": "note", "x": "Le détail des bâtiments et des personnes n'est gardé que pour aujourd'hui."}]
	var milieu: Vector2 = pl._coin(quartier) + Vector2.ONE * PlanCamp.LIEU * 0.5
	var loin := [roundi(pl.loin_de(milieu, "arbre")), roundi(pl.loin_de(milieu, "viande"))]
	if loin.max() > 0:
		o.append(_phrase("Dépôt le plus proche : à %d\u00a0m pour le bois, à %d\u00a0m pour la nourriture." % loin))
	var bats: Array = camp.village.batiments.values().filter(func(b): return pl.quartier_en(b.pos) == quartier)
	var pieux: Array = bats.filter(func(b): return b.type == "palissade")   # des dizaines de longueurs : une seule ligne
	bats = bats.filter(func(b): return b.type != "palissade") + pieux.slice(0, 1)
	if not bats.is_empty():
		o.append_array([_titre("Bâtiments"), {"t": "lignes", "genre": "effet", "forme": "b", "l": bats.map(func(b): return {"k": b.n, "nom": camp.village.infos(b).nom + (" × %d" % pieux.size() if b.type == "palissade" and pieux.size() > 1 else ""), "ic": camp.village.infos(b).icone,
			"note": camp.hud._etat_batiment(b).get_slice("\n", 0), "a": voir_objet.bind(b.n)})}])
	var qui: Array = camp.gens.gens.filter(func(p): return pl.quartier_en(p.pos) == quartier)
	if not qui.is_empty():
		o.append_array([_titre("Personnes"), {"t": "lignes", "genre": "effet", "forme": "p", "l": qui.map(func(p): return {"k": p.n, "nom": p.nom, "ic": Age6.EQUIPES[p.equipe].icone if p.equipe != "" else ("oisif" if camp.gens.attend(p) else ("walk" if p.arme == "" else "bouclier")),
			"note": camp.gens.activite(p), "a": voir_objet.bind(PlanCamp.PERSONNE + p.n)})}])
	o.append({"t": "faire", "x": "", "l": [["Aller voir ce lieu", "", "target", _aller_voir.bind(milieu)]]})
	return o


func _compte(v: PackedFloat32Array, mot: String) -> String:
	var n := 0 if v.is_empty() or is_nan(v[quartier]) else int(v[quartier])
	return "aucun%s %s" % ["e" if mot == "personne" else "", mot] if n == 0 else _n(n, mot)


## o : n° du bâtiment, ou PERSONNE + n° de personne ; son lieu devient celui qu'on regarde.
func voir_objet(o: int) -> void:
	var p := Vector2.INF
	if o >= PlanCamp.PERSONNE:
		var qui = camp.gens.personne(o - PlanCamp.PERSONNE)
		if qui:
			p = qui.pos
	elif camp.village.batiments.has(o):
		p = camp.village.batiments[o].pos
	if p != Vector2.INF:
		quartier = (plan as PlanCamp).quartier_en(p)
	super(o)


func _batiment(b: Dictionary) -> Array:
	var v = camp.village
	var o := [{"t": "tete", "retour": reculer, "nom": v.infos(b).nom, "sous": (plan as PlanCamp).nom_lieu((plan as PlanCamp).quartier_en(b.pos))}, _phrase(camp.hud._etat_batiment(b).trim_suffix(".") + ".")]
	if b.fini and camp.hud._etat_batiment(b) != v.infos(b).sert:
		o.append(_phrase(v.infos(b).sert + "."))
	if not b.file.is_empty():
		var l := []
		var rangs: Array = v.en_cours(b)
		for i in b.file.size():
			var q: String = b.file[i].quoi
			var part: float = b.file[i].t / v.duree_de(b.file[i])
			l.append({"k": i, "nom": "Une personne arrive" if q == "personne" else v.nom(q), "val": ("%d %%" % int(part * 100.0) + (", en attente" if v.attend(b, i) != "" else "")) if i in rangs else "ensuite", "part": part, "coul": Briques.SERIES[0]})
		o.append_array([_titre("En cours"), {"t": "lignes", "genre": "barre", "h": 42, "l": l}])
	o.append({"t": "faire", "x": "", "l": [["Aller voir ce bâtiment", "", "target", _aller_voir.bind(b.pos, {"genre": "tente" if b.n == 0 else "batiment", "n": b.n})]]})
	return o


func _personne(p) -> Array:
	var v = camp.village
	var t := trajet(p)
	var o := [{"t": "tete", "retour": reculer, "nom": p.nom, "sous": (v.equipes.titre(p) if v.equipes.titre(p) != "" else ("Femme" if p.femme else "Homme")) + ("" if p.ancetre == "" else ", descend " + Passage.de(p.ancetre))}, _phrase("%s. %s." % [camp.gens.activite(p), camp.hud._charge(p)])]
	if not t.is_empty():
		o.append({"t": "lignes", "genre": "info", "l": [{"k": "d", "nom": "Chemin du dépôt", "ic": "walk", "val": ch.ecrire("d", t[0]), "st": 0 if t[0] <= 30.0 else (1 if t[0] <= 45.0 else 2)}]})
	if not p.obeit():
		o.append(_phrase(camp.hud._vie_de(p).replace("\n", ". ") + "."))
	return o + [{"t": "faire", "x": "", "l": [["Choisir cette personne" if p.obeit() else "Aller voir cette personne", "", "target", func():
		fermer(true)
		if not p.obeit():
			_aller_voir(p.pos, {"genre": "habitant", "n": p.n})
			return
		camp.commandes.choisir([p])
		camp.commandes.centrer_choix()]]}]


func _aller_voir(p: Vector2, quoi := {}) -> void:
	fermer(true)
	camp.centrer(p)
	if not quoi.is_empty():
		camp.commandes.choisir([])
		camp.commandes.objet = quoi


# --- Évolutions et passage ------------------------------------------------------------------------

func _evolutions() -> Array:
	var v = camp.village
	var o := [{"t": "tete", "ic": "evolutions", "nom": "Évolutions", "sous": ["Âge I · Préhistoire", "Celles de l'Âge II et de l'Âge I", "Celles des Âges III, II et I", "Celles des Âges IV, III, II et I", "Celles des Âges V à I", "Celles des Âges VI à I", "Celles des Âges VI à I ; celles de l'Âge VII viendront"][v.age - 1]},
		{"t": "grand", "v": v.combien_acquises(), "f": "n", "st": -1, "ec": ["acquises sur %d" % v.evos().size(), 0, 0.0]}]
	var cours := []
	for b in v.batiments.values():
		for e in b.file:
			if v.evos().has(e.quoi) or e.quoi == Age2.PASSAGE:
				cours.append({"k": e.quoi, "nom": v.nom(e.quoi), "val": "%d %%" % int(v.avance(e.quoi) * 100.0), "part": v.avance(e.quoi), "coul": Briques.SERIES[0]})
	if not cours.is_empty():
		o.append_array([_titre("Recherche en cours"), {"t": "lignes", "genre": "barre", "h": 42, "forme": "c", "l": cours}])
	var boutons := []
	var dit := ""
	var ages := [[6, Age6.EVOS, Age6.BRANCHES], [5, Age5.EVOS, Age5.BRANCHES], [4, Age4.EVOS, Age4.BRANCHES], [3, Age3.EVOS, Age3.BRANCHES], [2, Age2.EVOS, Age2.BRANCHES], [1, Age.EVOS, Age.BRANCHES]].slice(maxi(0, 6 - v.age))
	for code in ages.reduce(func(l, a): return l + a[1].keys(), []):
		if v.sait(code) or v.en_recherche(code) or v.verrou(code) != "":
			continue
		var e: Array = v.evos()[code]
		var lieu: Dictionary = v.actifs(e[1])[0]
		if v.empeche(lieu, code) == "" and boutons.size() < 3:
			if boutons.is_empty():
				dit = "%s : %s." % [e[0], str(e[4]).left(1).to_lower() + str(e[4]).substr(1)]
			boutons.append(["Rechercher : " + e[0], _prix(v.prix_de(code)), e[5], _rechercher.bind(code)])
		elif dit == "" and boutons.is_empty():
			dit = "%s : %s" % [e[0], v.empeche(lieu, code)]
	if dit != "":
		o.append({"t": "faire", "x": dit, "l": boutons})
	for a in ages:
		o.append(_titre("Par branche" if v.age == 1 else "Âge %s, par branche" % Kit.ROMAINS[a[0]]))
		o.append({"t": "lignes", "genre": "barre", "h": 42, "forme": "b%d" % a[0], "l": a[2].map(func(x):
			var tout: Array = a[1].keys().filter(func(c): return c[mini(a[0] - 1, 1)] == x[0])   # la lettre suit le chiffre de l'âge
			var su: int = tout.filter(v.sait).size()
			return {"k": x[0], "nom": x[1], "val": "%d sur %d" % [su, tout.size()], "part": float(su) / tout.size(), "coul": Briques.SERIES[0]})})
	o.append({"t": "lien", "x": Fenetres.dire_age("Ouvrir l'arbre de l'Âge I"), "a": _ouvrir_arbre})
	return o


func _rechercher(code: String) -> void:
	var lieux: Array = camp.village.actifs("tente" if code == Age2.PASSAGE else camp.village.evos()[code][1])
	if not lieux.is_empty() and camp.village.lancer(lieux[0], code):
		dire("%s : recherche lancée.%s" % [camp.village.nom(code), " Relancez le temps pour qu'elle avance." if camp.pause else ""])
	montrer()


func _ouvrir_arbre() -> void:
	fermer()
	camp.hud.ouvrir_arbre()


func _passage() -> Array:
	var v = camp.village
	var c: Array = v.conditions()
	var suite: String = Village.SUIVANT[v.age]
	var l := []
	for i in c.size():
		l.append({"k": i, "nom": c[i].nom, "ic": c[i].icone, "note": c[i].texte, "val": "rempli" if c[i].rempli else ("en cours" if c[i].get("encours", false) and v.crise.en_cours() else "à faire")})
	if v.age == 3 and not v.crise.en_cours():
		for x in v.crise.preparatifs():
			l.append({"k": l.size(), "nom": Age4.CRISES[x[0]].nom, "ic": Age4.CRISES[x[0]].icone, "note": x[1], "val": "prêt" if x[2] else "à prévoir"})
	var dit: String = v.demande() + "."
	var tente: Dictionary = v.batiments.get(0, {})
	var boutons := []
	if v.en_recherche(Age2.PASSAGE):
		dit = "Passage en cours : %d %%.%s" % [int(v.avance(Age2.PASSAGE) * 100.0), "" if v.pret_a_passer() else " Il attend que toutes les conditions soient de nouveau remplies."]
	elif v.pret_a_passer():
		dit = "Tout est prêt pour l'%s." % suite
		if v.empeche(tente, Age2.PASSAGE) == "":
			boutons.append(["Passer à l'" + suite, _prix(v.prix_de(Age2.PASSAGE)), "acquis", _rechercher.bind(Age2.PASSAGE)])
		else:
			dit += " " + v.empeche(tente, Age2.PASSAGE)
	return [{"t": "tete", "ic": "acquis", "nom": "Vers l'" + suite, "sous": "Ce que l'%s demande" % suite},
		{"t": "grand", "v": ch.passage(), "f": "n", "st": -1, "ec": ["conditions remplies sur %d" % ch.passage_sur(), 0, 0.0]},
		{"t": "faire", "x": dit, "l": boutons} if not boutons.is_empty() else _phrase(dit),
		{"t": "lignes", "genre": "effet", "l": l}, {"t": "lien", "x": Fenetres.dire_age("Ouvrir l'arbre de l'Âge I"), "a": _ouvrir_arbre}]
