extends Control
## Souris et clavier du camp, avec les gestes d'Age of Empires. Clic gauche : choisir, ou poser le
## bâtiment préparé, ou tracer une route. Clic droit : donner un ordre. Dessine aussi le rectangle de sélection, les
## jauges et la file d'ordres.

const Monde := preload("res://bench/ages/monde.gd")
const Gens := preload("res://bench/ages/gens.gd")
const Dessin := preload("res://bench/ages/dessin.gd")
const Age := preload("res://bench/ages/age1.gd")
const Village := preload("res://bench/ages/village.gd")
const Repaire := preload("res://bench/ages/repaire.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Zones := preload("res://bench/ages/zones.gd")
const Age6 := preload("res://bench/ages/age6.gd")
const Equipes := preload("res://bench/ages/equipes.gd")

const VOIRIE := ["route", "effacer"]     # tracer ou effacer une route : pas besoin de choisir quelqu'un
const ZONAGE := {"zone_agricole": "agricole", "zone_residentielle": "residentielle", "zone_commerciale": "commerciale", "zone_industrielle": "industrielle", "zone_bureaux": "bureaux", "zone_effacer": ""}   # ni pour une zone
const VIE := Color(0.45, 0.85, 0.35)       # sur le paysage, les mêmes à tous les âges
const ENNEMI := Color(0.97, 0.27, 0.2)
const CASERNES := ["camp_militaire", "chateau", "arsenal", "manufacture_armes"]   # là où se forment des soldats
const SEUIL := 7.0               # px : au-delà, le clic devient un rectangle
const DOUBLE_MS := 350
const BORD := 10.0               # px du bord de l'image où la vue glisse
const GLISSE := 0.95             # part de l'image par seconde [PI]

const DABORD := "Bâtissez d'abord la grande tente (B)."
var camp
var choix: Array = []            # personnes choisies
var objet := {}                  # chose choisie : {genre, n} (arbre, tente, cerf…)
var survol := {}                 # sous la souris : {personne} ou {genre, n}
var groupes := {}                # chiffre → personnes
var pose := ""                   # bâtiment que l'on s'apprête à poser, ou l'un des gestes de VOIRIE
var grille := false              # B : la touche suivante prend une case des ordres
var _pose_suite := false         # un premier a été posé avec Maj : les suivants viennent après
var _trace := Vector2.INF        # palissade et route : la ligne part d'ici
var _ligne: Array = []           # ses longueurs : [place, tour, étirement, porte, convient]
var _troncon: Array = []         # mailles de route que l'on trace ou que l'on efface
var _troncon_dit := ""
var _troncon_bon := true         # assez de pierre pour lui
var _troncon_vu := ""            # ce pour quoi elles ont été cherchées
var _zone: Array = []            # mailles que l'on ajoute à une zone ou que l'on en retire
var _zone_lots: Array = []       # parcelles qui y tiendront
var _zone_dit := ""
var _zone_manque := ""           # ce qu'il manque pour la payer
var _zone_vu := ""
var _zone_ici := ""              # zone où les travailleurs choisis s'installeraient d'un clic droit
var _equipe_ici := Vector2.INF    # endroit où un clic droit enverrait les équipes choisies
var _peche := [0, -10000, ""]    # banc visé, quand on l'a regardé, ce que l'on y ferait
var _debut := Vector2.INF        # bouton gauche enfoncé ici
var _rectangle := false
var _dernier_clic := -10000
var _dernier_choix = null
var _dernier_groupe := [-1, -10000]
var _oisif := 0
var _glisse_molette := false
var _souris := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _actif() -> bool:
	return camp._booted and not camp.hud.fenetre_ouverte()


# --- Ce qu'il y a sous la souris -------------------------------------------------------------

## Rectangle à l'écran d'une personne, un peu élargi.
func _boite(p: Vector2, haut := 1.8, large := 0.45, marge := 5.0) -> Rect2:
	var y: float = camp.hauteur(p)
	var a := Vector3(p.x, y, p.y)
	# Sous la caméra ou derrière elle, la projection donne un rectangle immense : on ne vise pas cela.
	if (camp._cam.global_transform.affine_inverse() * (a + Vector3.UP * haut)).z > -camp.dist * 0.2 or camp._cam.is_position_behind(a):
		return Rect2(-9999, -9999, 0, 0)
	var bas: Vector2 = camp._cam.unproject_position(a)
	var tete: Vector2 = camp._cam.unproject_position(a + Vector3.UP * haut)
	var l := maxf(bas.distance_to(tete) * large / haut, 4.0)
	return Rect2(minf(bas.x, tete.x) - l, minf(bas.y, tete.y), absf(bas.x - tete.x) + l * 2.0, absf(bas.y - tete.y)).grow(marge)


## Une machine de siège se vise tout entière, et pas seulement celui qui la pousse ; de même, la voiture d'une équipe.
func _boite_de(p) -> Rect2:
	if p is Gens.Personne and p.equipe != "":
		return _boite(camp.dessin.equipes.ou(p), 2.6, 1.5) if camp.dessin.equipes.en_voiture(p) else _boite(p.pos)
	return _boite(p.pos, 2.3, 1.3) if p is Gens.Personne and camp.combat.siege(p) else (_boite(p.pos, 2.9, 1.0) if p is Gens.Personne and p.arme == "chevalier" else _boite(p.pos))


func personne_sous(e: Vector2) -> Gens.Personne:
	return _le_plus_pres(camp.gens.gens, e)


## De ces personnes ou de ces pillards, celui que ce point de l'écran désigne.
func _le_plus_pres(qui: Array, e: Vector2) -> Variant:
	var mieux = null
	var dmin := INF
	for p in qui:
		if p is Gens.Personne and p.dedans():
			continue
		var b := _boite_de(p)
		if b.has_point(e) and b.get_center().distance_to(e) < dmin:
			dmin = b.get_center().distance_to(e)
			mieux = p
	return mieux


## Personne, pillard, bête, ressource, bâtiment ou tente sous ce point de l'écran ; vide sinon.
## ennemi : dans une mêlée, c'est le pillard que l'on désigne, et non celui qui le combat.
func sous(e: Vector2, ennemi := false) -> Dictionary:
	var p := personne_sous(e)
	var x = _le_plus_pres(camp.combat.pillards, e)
	if x and (ennemi or not p):
		return {"genre": "pillard", "n": x.n}
	if p:
		return {"personne": p}
	for a in camp.monde.animaux:
		if a.lieu < 0 or (a.lieu > 0 and not choix.is_empty()):   # attelée ; dans l'enclos, l'ordre s'adresse au bâtiment
			continue
		if not a.mort and a.pos.distance_to(camp.vise) < camp.dist * 3.0 and _boite(a.pos, 1.5, 0.75).has_point(e):
			return {"genre": "cerf", "n": a.n}
	var sol: Vector2 = camp.sol_vise(e)
	if sol == Vector2.INF:
		return {}
	var de: Vector3 = camp._cam.project_ray_origin(e)
	var dir: Vector3 = camp._cam.project_ray_normal(e)
	var mieux := {}
	var tmin := INF
	# La vue plonge : ce que l'on vise est entre le point du sol et la caméra.
	for g in camp.monde.pres(sol, 16.0):
		var r: Array = {"arbre": [6.6 * float(g.get("ech", 1.0)), 1.7], "baies": [1.5, 1.5], "pierre": [1.2, 1.6], "poisson": [0.8, 2.1], "viande": [0.7, 1.2]}[g.genre]
		var y: float = maxf(camp.hauteur(g.pos), camp.WATER_Y)
		if g.genre == "arbre" and g.reste <= g.max - Dessin.TOMBE_A:
			r = [0.9, 1.6]
		var pts := Geometry3D.get_closest_points_between_segments(de, de + dir * 600.0, Vector3(g.pos.x, y, g.pos.y), Vector3(g.pos.x, y + r[0], g.pos.y))
		var ecart := pts[0].distance_to(pts[1])
		# Sous le feuillage, seul le tronc se vise : on voit le sol à côté.
		var large: float = r[1] if g.genre != "arbre" or pts[1].y > y + 2.6 else 0.7
		if ecart < large and de.distance_to(pts[0]) + ecart < tmin:
			tmin = de.distance_to(pts[0]) + ecart
			mieux = {"genre": g.genre, "n": g.n}
	if mieux.is_empty():
		for m in camp.combat.repaire.pieces.values():   # la plus proche de l'œil cache les autres
			var loin := _touche_repaire(m, de, dir)
			if loin < tmin:
				tmin = loin
				mieux = {"genre": "repaire", "n": m.n}
		if not mieux.is_empty():
			return mieux
		var char_: Dictionary = camp.village.charrette
		if not char_.is_empty() and sol.distance_to(char_.pos) < 1.7:
			return {"genre": "charrette", "n": 0}
		for b in camp.village.batiments.values():   # le plus proche de l'œil cache les autres
			var loin := _touche_batiment(b, sol, de, dir) if b.n > 0 or not b.fini else INF
			if loin < tmin:
				tmin = loin
				mieux = {"genre": "batiment", "n": b.n}
		if not mieux.is_empty():
			return mieux
		if not camp.village.monte():
			return {}
		var c: Vector2 = camp.monde.site + Monde.TENTE
		var y: float = camp.hauteur(c)
		var pts := Geometry3D.get_closest_points_between_segments(de, de + dir * 600.0, Vector3(c.x, y, c.y), Vector3(c.x, y + 6.0, c.y))
		if pts[0].distance_to(pts[1]) < lerpf(4.4, 0.6, clampf((pts[1].y - y) / 6.6, 0.0, 1.0)):
			return {"genre": "tente", "n": 0}
	return mieux


## À quelle distance de l'œil on touche ce bâtiment, par ses murs ou par son terrain ; INF : à côté.
func _touche_batiment(b: Dictionary, sol: Vector2, de: Vector3, dir: Vector3) -> float:
	var info: Dictionary = camp.village.infos(b)
	var c: Vector2 = camp.village.cotes(b)
	var y: float = camp.hauteur(b.pos)
	var d := (sol - Vector2(b.pos)).abs()
	if b.type == "palissade":   # en biais aussi, et mince
		if sol.distance_to(b.pos) < info.barre + 0.5:
			return de.distance_to(Vector3(sol.x, y, sol.y))
		var pts := Geometry3D.get_closest_points_between_segments(de, de + dir * 600.0, Vector3(b.pos.x, y, b.pos.y), Vector3(b.pos.x, y + info.haut, b.pos.y))
		return de.distance_to(pts[0]) if pts[0].distance_to(pts[1]) < info.barre * lerpf(1.0, 0.45, clampf((pts[1].y - y) / info.haut, 0.0, 1.0)) else INF
	if d.x < c.x and d.y < c.y:
		return de.distance_to(Vector3(sol.x, y, sol.y))
	if info.barre == 0.0 or info.haut < 1.5 or info.barre > 5.0:   # un champ, un enclos, une cour : bas et larges
		return INF
	var ou = AABB(Vector3(b.pos.x - c.x, y, b.pos.y - c.y), Vector3(c.x * 2.0, info.haut * 0.75, c.y * 2.0)).grow(-0.3).intersects_ray(de, dir)
	return de.distance_to(ou) if ou != null else INF


## À quelle distance de l'œil on touche la maison du chef ou cette longueur de l'enceinte ; INF : à côté.
func _touche_repaire(m: Dictionary, de: Vector3, dir: Vector3) -> float:
	var r: float = Repaire.MAISON_R if m.type == "maison" else 1.0
	var haut: float = {"maison": 5.5, "porte": 5.5}.get(m.type, 4.2)
	var q = AABB(Vector3(m.pos.x - r, camp.hauteur(m.pos) - 1.0, m.pos.y - r), Vector3(r * 2.0, haut, r * 2.0)).intersects_ray(de, dir)
	return de.distance_to(q) if q != null else INF


func place_objet(o: Dictionary) -> Vector2:
	match o.genre:
		"zone": return o.pos if camp.village.zones.mailles.values().has(o.type) else Vector2.INF
		"habitant":
			var p: Gens.Personne = camp.gens.personne(o.n)
			return p.pos if p and p.habitant > 0 else Vector2.INF
		"repaire": return camp.combat.repaire.pieces[o.n].pos if camp.combat.repaire.pieces.has(o.n) else Vector2.INF
		"batiment": return camp.village.batiments[o.n].pos if camp.village.batiments.has(o.n) else Vector2.INF
		"tente": return camp.monde.site + Monde.TENTE
		"charrette": return camp.village.charrette.get("pos", Vector2.INF)
		"cerf": return camp.monde.animal(o.n).pos
		"pillard":
			var x = camp.combat.pillard(o.n)
			return x.pos if x else Vector2.INF
	return camp.monde.gisements[o.n].pos if camp.monde.gisements.has(o.n) else Vector2.INF


## Ce que ferait un clic droit ici, en clair ; vide si personne n'est choisi.
func intention() -> String:
	if pose == "palissade" and not _ligne.is_empty():
		return _dire_ligne()
	if pose in VOIRIE:
		return _troncon_dit if camp.sol_vise(_souris) != Vector2.INF else ""
	if pose in ZONAGE:
		return _zone_dit if camp.sol_vise(_souris) != Vector2.INF else ""
	if pose != "":
		var sol: Vector2 = camp.sol_vise(_souris)
		if sol == Vector2.INF:
			return ""
		var raison := _pourquoi_pas(pose, camp.village.caler(sol, pose))
		return raison if raison != "" or not _loin_des_routes(pose, sol) else "Aucune route venue %s ne touche cet endroit : il faudra en tracer une" % camp.village.de_la_maison()
	if _zone_ici != "":
		return _dire_installer(_zone_ici)
	if not choix.is_empty() and equipes().size() == choix.size():
		return _dire_equipe()
	if choix.is_empty() or survol.is_empty() or survol.has("personne"):
		return ""
	if ouvriers().is_empty() and not survol.genre in ["pillard", "tente", "charrette", "repaire"]:   # un combattant ne travaille pas
		return "Aller là"
	match survol.genre:
		"pillard": return _dire_attaque(camp.combat.pillard(survol.n))
		"repaire": return _dire_assaut(camp.combat.repaire.pieces.get(survol.n, {}))
		"tente": return ("Rapporter " if choix.any(func(p): return p.charge > 0) else "Aller ") + camp.village.a_la_maison()
		"charrette":
			if not camp.village.monte() and choix.any(func(p): return p.charge > 0):
				return "Rapporter à la charrette"
			return "Tirer la charrette" if camp.village.charrette.par == 0 else "Accompagner la charrette"
		"cerf":
			if camp.monde.animal(survol.n).espece == "cerf":
				return "Chasser le cerf"
			return "Capturer la chèvre (Ctrl : la chasser)" if _capturable(survol.n) else "Chasser la chèvre"
		"batiment":
			var b: Dictionary = camp.village.batiments[survol.n]
			if Zones.vide(b) and not ouvriers().is_empty():
				return "S'installer ici : %s" % str(camp.village.infos(b).nom).to_lower()
			if not b.fini:
				return "Bâtir : %s" % camp.village.infos(b).nom
			if b.type == "piege":
				return "Prendre la chèvre" if _dans_le_piege(b) > 0 else "Aller au piège"
			if not camp.village.en_service(b):
				return "Inactif : " + camp.village.defaut(b)
			if b.get("chez", 0) > 0:
				return "Aller là (ce champ est à une famille)"
			if Gens.METIERS.has(b.type):
				return {"parcelles": "Cultiver", "ferme": "Soigner les bêtes", "poterie": "Façonner des poteries", "tissage": "Tisser", "echoppe": "Fabriquer des biens", "imprimerie": "Imprimer des livres", "manufacture_tissus": "Travailler à la manufacture"}[b.type if b.type != "echoppe" or not camp.village.grand(b) else "manufacture_tissus"]
			if b.type == "chateau":
				var n: int = camp.village.chateaux.places(b)
				return "S'abriter %s : %s" % [camp.village.chateaux.au(), "plus de place" if n == 0 else ("1 place" if n == 1 else "%d places" % n)]
			if b.type == "menuiserie" and (b.chariots > 0 or choix.any(func(p): return p.chariot)):
				if choix.all(func(p): return p.chariot):
					return "Rendre le chariot"
				return "Prendre un chariot" if b.chariots > 0 else "Il n'y a plus de chariot ici"
			return "Rapporter ici" if choix.any(func(p): return p.charge > 0 and p.porte in camp.village.infos(b).depots) else "Aller là"
	return _pecher(survol.n) if survol.genre == "poisson" and camp.village.sait("2D2") else Village.gisement(survol.genre)[1]


func _dire_installer(type: String) -> String:
	var z = camp.village.zones
	if z.attend(type) != "":
		return z.attend(type)
	var n: int = z.vides(type).size()
	if n == 0:
		return "Aucun bâtiment n'attend quelqu'un ici" + (" : le prochain sort bientôt de terre" if not z.libres(type).is_empty() else "")
	return "S'installer : %s quelqu'un  ·  Ctrl : y aller seulement" % ("%d bâtiments attendent" % n if n > 1 else "1 bâtiment attend")


## Ce que ferait ici un clic droit des équipes choisies.
func _dire_equipe() -> String:
	var eq = camp.village.equipes
	var qui := equipes()
	var i := _urgence(survol, _equipe_ici)
	if not i.is_empty():
		var k: String = Equipes.pour(i.genre)
		if qui.any(func(p): return p.equipe == k):
			return {"incendie": "Éteindre l'incendie", "vol": "Arrêter le voleur", "malaise": "Soigner le malade"}[i.genre]
		return "%s : %s" % [Age6.INCIDENTS[i.genre].nom, {"incendie": "il faut des pompiers", "vol": "il faut la police", "malaise": "il faut une ambulance"}[i.genre]]
	if survol.is_empty() and _equipe_ici == Vector2.INF or survol.has("personne"):
		return ""
	if survol.get("genre", "") == "pillard":
		return "Les équipes de la ville ne combattent pas"
	if survol.get("genre", "") == "batiment" and qui.any(func(p): return p.depart == survol.n):
		return "Rentrer " + eq.a_la_base(qui.filter(func(p): return p.depart == survol.n)[0])
	if qui.all(func(p): return p.equipe == "police"):
		return "Patrouiller ici"
	return "Faire la tournée de ce quartier" if qui.all(func(p): return p.equipe == "eboueurs") else "Attendre ici"


## Attaquer quelqu'un ; un garde derrière son mur ne s'atteint que de loin.
func _dire_attaque(x) -> String:
	var armes := choix.filter(func(p): return p.arme != "")
	if armes.is_empty():
		return "Attaquer le pillard sans arme"
	if x == null or not x.garde:
		return "Attaquer le pillard"
	return "Attaquer le garde" if armes.any(func(p): return not camp.combat.siege(p) and camp.combat.repaire.atteint(p, x.pos)) else "Ouvrir une brèche pour l'atteindre"


func _dire_assaut(m: Dictionary) -> String:
	if m.is_empty():
		return ""
	var armes := choix.filter(func(p): return p.arme != "")
	if armes.is_empty():
		return "Il faut des combattants pour attaquer le repaire"
	if m.type != "maison":
		var quoi := "Abattre la porte" if m.type == "porte" else "Abattre ce mur"
		return quoi + (" : très long sans %s" % ("bombarde" if camp.village.age < 5 else "canon") if camp.combat.repaire.pierre and not armes.any(func(p): return Age2.COMBATTANTS[p.arme].get("perce", false)) else "")
	return "Abattre la maison du chef" if armes.any(func(p): return camp.combat.repaire.atteint(p, camp.combat.repaire._approche(p, m))) else "Ouvrir une brèche vers la maison du chef"


## Pêcher à pied, en bateau, ou pas du tout ; regardé deux fois par seconde, le chemin sur l'eau est long.
func _pecher(n: int) -> String:
	var t := Time.get_ticks_msec()
	if _peche[0] != n or t - int(_peche[1]) > 500:
		var g: Dictionary = camp.monde.gisements[n]
		var en_bateau: bool = choix.any(func(p): return p.bateau > 0) or not camp.village.bateau_pour(choix[0].pos, g).is_empty()
		_peche = [n, t, "Pêcher en bateau" if en_bateau else ("Trop loin de la rive : il faut un bateau libre dans un camp de pêche proche" if g.get("large", false) else str(Monde.GENRES.poisson.faire))]
	return _peche[2]


# --- Choisir ---------------------------------------------------------------------------------

func choisir(qui: Array, ajouter := false) -> void:
	if not ajouter:
		choix.clear()
	for p in qui:
		if not p in choix and p.obeit():
			choix.append(p)
	choix.sort_custom(func(a, b): return a.n < b.n)
	objet = {}


## Ceux du choix qui travaillent : un combattant ne bâtit pas et ne rapporte rien.
func ouvriers() -> Array:
	return choix.filter(func(p): return p.arme == "" and p.equipe == "")


## Ceux du choix qui sont d'une équipe de la ville : elles ne bâtissent pas, ne récoltent pas, ne combattent pas.
func equipes() -> Array:
	return choix.filter(func(p): return p.equipe != "")


func _basculer(p) -> void:
	if p in choix:
		choix.erase(p)
	else:
		choisir([p], true)


## Tous ceux de l'image qui font le même métier que cette personne : habitants, défenseurs, frondeurs, archers.
func a_l_ecran(comme) -> Array:
	var vue := get_viewport_rect()
	return camp.gens.gens.filter(func(p): return p.arme == comme.arme and p.equipe == comme.equipe and p.obeit() and vue.has_point(_boite_de(p).get_center()))


func _clic(e: Vector2, maj: bool, ctrl: bool) -> void:
	var s := sous(e)
	var t := Time.get_ticks_msec()
	var p = s.get("personne")
	if p and not p.obeit():   # installé : on peut suivre sa vie, pas le diriger
		choix.clear()
		objet = {"genre": "habitant", "n": p.n}
	elif p:
		if ctrl or (p == _dernier_choix and t - _dernier_clic < DOUBLE_MS):   # toutes celles de l'image
			choisir(a_l_ecran(p), maj)
		elif maj:
			_basculer(p)
		else:
			choisir([p])
	elif not maj:
		choix.clear()
		objet = s if not s.is_empty() else _zone_sous(e)
	_dernier_choix = p
	_dernier_clic = t


## La zone dont on voit le sol ici.
func _zone_sous(e: Vector2) -> Dictionary:
	var q: Vector2 = camp.sol_vise(e)
	var type: String = camp.village.zones.en(q) if q != Vector2.INF else ""
	return {"genre": "zone", "n": 0, "type": type, "pos": q} if type != "" else {}


func _rect(maj: bool) -> void:
	var r := Rect2(_debut, Vector2.ZERO).expand(_souris).abs()
	var dedans: Array = camp.gens.gens.filter(func(p): return r.intersects(_boite(camp.dessin.equipes.ou(p) if p.equipe != "" else p.pos, 1.8, 0.3, 0.0)))
	if maj:
		choisir(dedans, true)
	else:
		choisir(dedans)


# --- Bâtir -----------------------------------------------------------------------------------

## Le bâtiment suit la souris jusqu'au clic gauche ; clic droit ou Échap : renoncer.
func preparer(type: String) -> void:
	var raison := _ce_qui_manque(type)
	if raison != "":
		camp.hud.dire(raison)
		return
	pose = type
	_pose_suite = false
	_trace = Vector2.INF


func _ce_qui_manque(type: String) -> String:
	var v: String = camp.village.verrou(type)
	return v if v != "" else camp.village.manque_pour(camp.village.prix_bat(type))


func _pourquoi_pas(type: String, p: Vector2) -> String:
	var r := _ce_qui_manque(type)
	return r if r != "" else camp.village.refus(type, p)


## Ce bâtiment, posé là, ne serait touché par aucune route venue de la grande tente.
func _loin_des_routes(type: String, p: Vector2) -> bool:
	return not type in Village.SANS_ROUTE and not camp.village.routes.toucherait(type, camp.village.caler(p, type))


func _poser(e: Vector2, maj: bool) -> void:
	var p: Vector2 = camp.sol_vise(e)
	if p == Vector2.INF:
		return
	p = camp.village.caler(p, pose)
	var raison := _pourquoi_pas(pose, p)
	if raison != "":
		camp.hud.dire(raison)
		return
	var b: Dictionary = camp.village.fonder(pose, p)
	if b.is_empty():                  # une gare dont la voie ne trouve pas de passage : le message est déjà parti
		return
	camp.gens.employer(ouvriers(), b, _pose_suite)
	_pose_suite = maj
	if not maj:
		pose = ""
		camp.hud.ordres.fermer()


## Palissade ou rempart : la ligne du point pressé jusqu'à la souris. La réserve paie les premières longueurs.
func _tendre(p: Vector2) -> void:
	_ligne = camp.village.ligne(_trace if _trace != Vector2.INF else p, p)
	var res: String = camp.village.prix_bat("palissade").keys()[0]
	@warning_ignore("integer_division")
	var reste: int = camp.gens.stock[res] / int(camp.village.prix_bat("palissade")[res])
	for e in _ligne:
		var bon: bool = reste > 0 and camp.village.refus("palissade", e[0]) == ""
		reste -= int(bon)
		e.append(bon)


func _dire_ligne() -> String:
	var n := _ligne.filter(func(e): return e[4]).size()
	if n == 0:
		return _pourquoi_pas("palissade", _ligne[0][0])
	var res: String = camp.village.prix_bat("palissade").keys()[0]
	var prix: int = camp.village.prix_bat("palissade")[res]
	return ("Appuyer, puis glisser : %d %s par longueur" % [prix, res] if _trace == Vector2.INF else "%d m : %d %s" % [roundi(_ligne.reduce(func(l, e): return l + (2.0 * e[2] if e[4] else 0.0), 0.0)), n * prix, res]) \
		+ (", avec une porte" if _ligne.any(func(e): return e[3] and e[4]) else "") + ("  ·  en rouge : %d sans place ou sans %s" % [_ligne.size() - n, res] if n < _ligne.size() else "")


## Route : ce qui sera tracé ou effacé si l'on relâche ici, et ce que cela change pour les bâtiments.
func _tendre_route(p: Vector2) -> void:
	var r = camp.village.routes
	var de := _trace if _trace != Vector2.INF else p
	var vu := "%s %s %s %d %d %d %d" % [pose, camp.monde.maille(de), camp.monde.maille(p), r.mailles.size(), camp.village.batiments.size(), camp.gens.stock.pierre, camp.gens.stock.bois]
	if vu == _troncon_vu:
		return
	_troncon_vu = vu
	_troncon_bon = true
	var trace: bool = pose == "route"
	_troncon = r.trace(de, p) if trace else r.sous(de, p)
	if _troncon.is_empty():
		_troncon_dit = "Aucune route ne peut aller là" if trace else ("Appuyer, puis glisser sur une route pour l'effacer" if _trace == Vector2.INF else "Rien à effacer ici")
		return
	var apres: Dictionary = r.mailles.duplicate()
	for c in _troncon:
		if trace:
			apres[c] = true
		else:
			apres.erase(c)
	var reseau: Dictionary = r.reseau(apres)
	var l: Array = camp.village.batiments.values().filter(func(b): return not b.type in Village.SANS_ROUTE and b.route != trace and r.touche(b, reseau) == trace)
	_troncon_dit = ("Appuyer, puis glisser" if trace else "Effacer") if _trace == Vector2.INF else ("%d m de route" if trace else "%d m à effacer") % (_troncon.size() * 2)
	if not trace:
		_troncon_dit += "  ·  ne reliera plus " + camp.village.liste(l) if not l.is_empty() else ""
		return
	var prix: Dictionary = r.prix(_troncon)
	if _trace == Vector2.INF:
		_troncon_dit += " : %s tous les 2 m" % Village.dire_prix(prix) if not prix.is_empty() else ""
		return
	_troncon_bon = camp.village.manque_pour(prix) == ""
	if not r.ponts_de(_troncon).is_empty():
		_troncon_dit += ", avec un pont"
	_troncon_dit += " : " + Village.dire_prix(prix) if not prix.is_empty() else ""
	if not _troncon_bon:
		_troncon_dit += "  ·  il en manque %d" % (prix.pierre - camp.gens.stock.pierre) if prix.size() == 1 else "  ·  i" + camp.village.manque_pour(prix).substr(1).trim_suffix(".")
	elif not l.is_empty():
		_troncon_dit += "  ·  relie " + camp.village.liste(l)
	elif not reseau.has(_troncon[0]):
		_troncon_dit += "  ·  ne mène pas encore " + camp.village.a_la_maison()


## Zone : le rectangle du point pressé jusqu'à la souris, son prix et combien de bâtiments y pousseraient.
func _tendre_zone(p: Vector2) -> void:
	var z = camp.village.zones
	var type: String = ZONAGE[pose]
	var de := _trace if _trace != Vector2.INF else p
	var vu := "%s %s %s %d %d %d %d %s" % [pose, camp.monde.maille(de), camp.monde.maille(p), z.mailles.size(), camp.village.batiments.size(), camp.village.routes.mailles.size(), int(_trace == Vector2.INF), "%s %s" % [camp.gens.stock.bois, camp.gens.stock.pierre] if _zone_manque != "" else ""]
	if vu == _zone_vu:
		return
	_zone_vu = vu
	_zone = z.rectangle(de, p).filter(func(c): return z.mailles.get(c, "") != type)
	_zone_lots = []
	_zone_manque = ""
	if type != "" and z.attend(type) != "":
		_zone = []
		_zone_vu = ""   # cela peut changer d'un instant à l'autre
		_zone_dit = "%s. %s" % [Age3.ZONES[type].nom, z.attend(type)]
		return
	if _trace == Vector2.INF:
		if type == "":
			_zone_dit = "Appuyer, puis glisser sur une zone pour l'effacer ; ce qui est bâti reste"
		else:
			_zone_lots = z.libres(type)
			_zone_dit = "%s : appuyer, puis glisser le long d'une route" % Age3.ZONES[type].nom if not z.rectangle(p, p).is_empty() else "Une zone se trace sur la terre ferme, dans votre territoire"
		return
	if type == "":
		_zone = _zone.filter(func(c): return z.mailles.has(c))
		_zone_dit = "%d m² à effacer" % (_zone.size() * 4) if not _zone.is_empty() else "Aucune zone ici"
		return
	_zone_lots = z.tiendraient(type, _zone)
	var plus: int = _zone_lots.size() - z.libres(type).size()
	var prix: Dictionary = z.prix(type, _zone)
	_zone_manque = camp.village.manque_pour(prix)
	_zone_dit = "Déjà dans cette zone, ou hors du territoire"
	if not _zone.is_empty():
		_zone_dit = ("%s  ·  " % Village.dire_prix(prix) if not prix.values().all(func(n): return n == 0) else "") + ("%d bâtiments de plus y pousseront" % plus if plus > 1 else ("1 bâtiment de plus y poussera" if plus == 1 else "Rien n'y poussera : il faut une route en service, et de la place le long d'elle"))
	if _zone_manque != "":
		_zone_dit += "  ·  i" + _zone_manque.substr(1).trim_suffix(".")


## Fin du tracé d'une route : elle est là, ou n'est plus là, aussitôt.
func _tracer_route(p: Vector2) -> void:
	var r = camp.village.routes
	var l: Array = r.trace(_trace, p) if pose == "route" else r.sous(_trace, p)
	_trace = Vector2.INF
	_troncon_vu = ""
	if pose == "effacer":
		if l.is_empty() and r.mailles.has(camp.monde.maille(p)):
			camp.hud.dire("%s garde toujours sa route." % camp.village.infos(camp.village.batiments[0]).nom)
		r.effacer(l)
	elif l.is_empty():
		camp.hud.dire("Aucune route ne peut aller là.")
	else:
		var manque: String = camp.village.tracer(l)
		if manque != "":
			camp.hud.dire(manque)


## Fin du tracé : les personnes choisies se partagent la ligne.
func _tracer(e: Vector2, maj: bool) -> void:
	var p: Vector2 = camp.sol_vise(e)
	var de := _trace
	if pose in VOIRIE and p != Vector2.INF:
		_tracer_route(p)
		return
	if pose in ZONAGE and p != Vector2.INF:
		var type: String = ZONAGE[pose]
		if type != "" and camp.village.zones.attend(type) != "":
			camp.hud.dire(camp.village.zones.attend(type) + ".")
		elif camp.village.zones.tracer(type, _trace, p) == 0 and _zone_manque != "":
			camp.hud.dire(_zone_manque)
		_trace = Vector2.INF
		return
	_trace = Vector2.INF
	if p == Vector2.INF:
		return
	var l: Array = camp.village.palisser(de, camp.village.caler(p))
	if l.is_empty():
		camp.hud.dire(_pourquoi_pas("palissade", de))
		return
	var qui := ouvriers()
	for k in qui.size():
		@warning_ignore("integer_division")
		camp.gens.employer([qui[k]], l[k * l.size() / qui.size()], _pose_suite)
	_pose_suite = maj
	if not maj:
		pose = ""
		camp.hud.ordres.fermer()


## Bâtiment choisi : chantier annulé, ou démolition.
func retirer() -> void:
	if objet.get("genre", "") == "batiment" and camp.village.batiments.has(objet.n):
		camp.village.zones.oublier(camp.village.batiments[objet.n])
		camp.village.retirer(camp.village.batiments[objet.n])
		objet = {}


## Une chèvre se capture vivante si l'on sait le faire et si un enclos a de la place.
func _capturable(n: int) -> bool:
	return camp.monde.animal(n).espece == "chevre" and camp.village.sait_capturer() and not camp.village.enclos_libre(camp.monde.animal(n).pos).is_empty()


func _dans_le_piege(b: Dictionary) -> int:
	for a in camp.monde.animaux:
		if a.piege == b.n:
			return a.n
	return 0


## Grande tente, ou bâtiment où se forment des soldats, choisi : d'où viennent des personnes. Vide si c'est autre chose.
func _d_ou_l_on_vient() -> Dictionary:
	if objet.get("genre", "") == "tente":
		return camp.village.batiments[0] if camp.village.monte() else {}
	var b: Dictionary = camp.village.batiments.get(objet.n, {}) if objet.get("genre", "") == "batiment" else {}
	return b if not b.is_empty() and b.type in CASERNES and b.fini else {}


## Clic droit alors : les personnes qui arrivent iront là, et s'y mettront au travail.
func rallier(e: Vector2) -> void:
	var s := sous(e)
	var p: Vector2 = camp.sol_vise(e)
	var b := _d_ou_l_on_vient()
	if s.get("genre", "") == "tente" if b.n == 0 else s.get("n", 0) == b.n and s.get("genre", "") == "batiment":
		b.ralliement = {}
		return
	if p == Vector2.INF:
		return
	b.ralliement = {"pos": p}
	if s.get("genre", "") == "batiment":
		b.ralliement = {"pos": place_objet(s), "b": s.n}
	elif Monde.GENRES.has(s.get("genre", "")):
		b.ralliement = {"pos": place_objet(s), "g": s.n, "genre": s.genre}
	camp.dessin.reperer(b.ralliement.pos, 1.2, true)


# --- Ordonner --------------------------------------------------------------------------------

func ordre_ici(e: Vector2, maj: bool, ctrl := false) -> void:
	if _trace != Vector2.INF:
		_trace = Vector2.INF
		return
	if pose != "":
		pose = ""
		return
	if choix.is_empty():
		if not _d_ou_l_on_vient().is_empty():
			rallier(e)
		return
	var s := sous(e, true)
	if s.is_empty() or s.has("personne"):
		var p: Vector2 = camp.sol_vise(e)
		if p != Vector2.INF:
			diriger({}, p, maj, ctrl)
			_sans_les_equipes(func():
				var type := _zone_pour(p, ctrl)
				if type != "":
					installer(type, p, maj)
				else:
					aller(p, maj))
		return
	agir(s, maj, ctrl)


## Zone de ce point, si des travailleurs choisis peuvent s'y installer ; sur une route, ou avec Ctrl, on y va seulement.
func _zone_pour(p: Vector2, ctrl := false) -> String:
	if ctrl or camp.village.age < 3 or camp.village.routes.mailles.has(camp.monde.maille(p)) or not ouvriers().any(func(q): return not q.renfort):
		return ""
	return camp.village.zones.en(p)


## Les travailleurs choisis s'installent ; les combattants, eux, y vont.
func installer(type: String, p: Vector2, maj := false) -> void:
	var z = camp.village.zones
	if z.attend(type) != "":
		camp.hud.dire(z.attend(type) + ".")
		return
	var armes := choix.filter(func(q): return q.arme != "" or q.renfort)
	if not armes.is_empty():
		camp.gens.aller(armes, p, maj)
	z.installer(choix, type, p, maj)
	camp.dessin.reperer(p, 2.0, true)


## Les travailleurs choisis entrent au château, tant qu'il y a de la place ; les combattants, eux, vont devant.
func abriter(b: Dictionary, maj := false) -> void:
	var qui: Array = ouvriers()
	var n: int = camp.village.chateaux.places(b) + qui.filter(func(p): return p.ordre.get("type", "") == "abriter" and p.bat() == b.n).size()
	if qui.size() > n:
		camp.hud.dire(camp.village.chateaux.complet() if n == 0 else "%s n'a plus que %d place%s." % [camp.hud._maj(camp.village.chateaux.le_nom()), n, "s" if n > 1 else ""])
	camp.gens.abriter(qui.slice(0, n), b, maj)
	var armes := choix.filter(func(p): return p.arme != "")
	if not armes.is_empty():
		camp.gens.employer(armes, b, maj)


func aller(p: Vector2, maj: bool) -> void:
	if not equipes().is_empty():
		diriger({}, p, maj)
		_sans_les_equipes(aller.bind(p, maj))
		return
	var m: float = camp.monde.cote * 0.5 - 4.0
	p = p.clamp(-Vector2.ONE * m, Vector2.ONE * m)
	camp.gens.aller(choix, p, maj)
	camp.dessin.reperer(p)


## Ordre sur une chose : attaquer, récolter, chasser, capturer, bâtir, cultiver, rapporter. Tente n° −1 : au
## dépôt le plus proche. chasse : la bête, même si l'on pourrait la capturer.
func agir(s: Dictionary, maj := false, chasse := false) -> void:
	if not equipes().is_empty():
		diriger(s, place_objet(s) if int(s.get("n", 0)) >= 0 else Vector2.INF, maj, chasse)
		_sans_les_equipes(agir.bind(s, maj, chasse))
		return
	if s.genre == "tente" and not camp.village.monte():
		s = {"genre": "charrette", "n": 0}
	match s.genre:
		"charrette":
			var charges := choix.filter(func(p): return p.charge > 0 and not camp.village.monte())
			camp.gens.deposer(charges, maj)
			var vides := choix.filter(func(p): return not p in charges and not camp.gens.tire(p))
			if camp.village.charrette.par == 0:
				camp.gens.tirer(vides, maj)
			else:
				camp.gens.aller(vides, camp.village.charrette.pos, maj)
		"tente":
			var charges := choix.filter(func(p): return p.charge > 0)
			var vides := choix.filter(func(p): return p.charge == 0)
			camp.gens.deposer(charges, maj, s.n)
			if not vides.is_empty():
				camp.gens.aller(vides, camp.monde.site + Monde.FEU + Vector2(0.0, 5.0), maj)
		"cerf":
			if _capturable(s.n) and not chasse:
				camp.gens.capturer(choix, camp.monde.animal(s.n), maj)
			else:
				camp.gens.chasser(choix, camp.monde.animal(s.n), maj)
		"pillard":
			camp.gens.attaquer(choix, camp.combat.pillard(s.n), maj)
		"repaire":
			if choix.all(func(p): return p.arme == ""):
				camp.hud.dire(_dire_assaut(camp.combat.repaire.pieces[s.n]) + ".")
				return
			camp.gens.assaillir(choix, s.n, maj)
		"batiment":
			var b: Dictionary = camp.village.batiments[s.n]
			if Zones.vide(b) and not ouvriers().is_empty():
				installer(Age3.ZONES.keys().filter(func(z): return Age3.ZONES[z].bat == b.type)[0], b.pos, maj)
				return
			var prise := _dans_le_piege(b) if b.type == "piege" else 0
			if prise > 0 and _capturable(prise):
				camp.gens.capturer(choix.slice(0, 1), camp.monde.animal(prise), maj)
			elif b.type == "chateau" and camp.village.en_service(b) and b.fini and not ouvriers().is_empty():
				abriter(b, maj)
			else:
				camp.gens.employer(choix, b, maj)
		_:
			camp.gens.recolter(choix, camp.monde.gisements[s.n], maj)
	var r: float = Repaire.MAISON_R + 0.6 if s.genre == "repaire" and camp.combat.repaire.pieces[s.n].type == "maison" else Dessin.rayon(s.genre)
	camp.dessin.reperer(place_objet(s), r, true, camp.village.cotes(camp.village.batiments[s.n]) if s.genre == "batiment" else (Vector2.ONE * r if s.genre == "repaire" else Vector2.ZERO))


## Ce qui se passe à cet endroit : dans le bâtiment désigné, ou à deux pas de ce point du sol.
func _urgence(s: Dictionary, p: Vector2) -> Dictionary:
	for i in camp.village.equipes.incidents:
		if s.get("genre", "") == "batiment" and i.b == s.n or s.is_empty() and p != Vector2.INF and p.distance_to(i.pos) < 3.0:
			return i
	return {}


## Clic droit des équipes : une urgence de leur métier, leur bâtiment, ou un endroit. La police y fait des rondes et les
## éboueurs leur tournée ; avec Ctrl, ou pour les autres, on y va et l'on y attend. n° −1 : chacune à son bâtiment.
func diriger(s: Dictionary, p: Vector2, maj := false, ctrl := false) -> void:
	var qui := equipes()
	if qui.is_empty():
		return
	var eq = camp.village.equipes
	var i := _urgence(s, p)
	if not i.is_empty():
		if eq.secourir(qui, i, maj) == 0:
			camp.hud.dire(_dire_equipe() + "." if survol == s else "Ce n'est pas leur métier.")
		camp.dessin.reperer(i.pos, 2.0, true)
		return
	if s.get("genre", "") == "pillard":
		camp.hud.dire("Les équipes de la ville ne combattent pas : elles restent à leur service.")
		return
	var chez := qui.filter(func(q): return p == Vector2.INF or s.get("genre", "") == "batiment" and q.depart == s.n)
	eq.rentrer(chez, maj)
	var reste := qui.filter(func(q): return not q in chez)
	if s.get("genre", "") == "batiment" and camp.village.batiments.has(s.n):
		p = camp.village.devant(camp.village.batiments[s.n], 1.5)
	if not ctrl:
		var faits: Array = eq.confier(reste, p, maj)
		reste = reste.filter(func(q): return not q in faits)
	camp.gens.aller(reste, p, maj)
	if p != Vector2.INF:
		camp.dessin.reperer(p, 2.0, qui.all(func(q): return q.equipe in ["police", "eboueurs"]))


## Le même clic, pour les autres personnes choisies.
func _sans_les_equipes(faire: Callable) -> void:
	var tous := choix
	choix = choix.filter(func(p): return p.equipe == "")
	if not choix.is_empty():
		faire.call()
	choix = tous


func arreter() -> void:
	camp.gens.arreter(choix)


## Personne sans ouvrage suivante (toutes avec Maj), et la vue va sur elle.
func oisif(toutes := false) -> void:
	var l: Array = camp.gens.sans_ouvrage()
	if l.is_empty():
		camp.hud.dire("Tout le monde est occupé.")
		return
	if toutes:
		choisir(l)
		return
	_oisif = (_oisif + 1) % l.size() if choix.size() == 1 and choix[0] in l else 0
	if choix.size() == 1 and l[_oisif] == choix[0]:
		_oisif = (_oisif + 1) % l.size()
	choisir([l[_oisif]])
	camp.centrer(l[_oisif].pos)


func tente() -> void:
	choix.clear()
	objet = {"genre": "tente" if camp.village.monte() else "batiment", "n": 0} if camp.village.batiments.has(0) else {}
	camp.centrer(camp.monde.site if not objet.is_empty() else camp.village.charrette.pos)


## Prend ou repose l'outil Zones.
func zoner() -> void:
	tracer_des_routes(not pose in ZONAGE, "zone_agricole")


## Prend ou repose l'outil Route, ou l'un des gestes de l'outil Zones.
func tracer_des_routes(oui := true, geste := "route") -> void:
	if oui and not camp.village.monte():
		camp.hud.dire(DABORD)
		return
	pose = geste if oui else ""
	_trace = Vector2.INF
	_troncon_vu = ""
	_zone_vu = ""


func centrer_choix() -> void:
	if choix.is_empty():
		camp.centrer(place_objet(objet) if not objet.is_empty() else (camp.monde.site if camp.village.batiments.has(0) else camp.village.charrette.pos))
		return
	var c := Vector2.ZERO
	for p in choix:
		c += p.pos
	camp.centrer(c / choix.size())


func _groupe(k: int, ctrl: bool, maj: bool) -> void:
	if ctrl:
		if choix.is_empty():
			return
		for g in groupes.values():       # une personne n'est que dans un groupe
			for p in choix:
				g.erase(p)
		groupes[k] = choix.duplicate()
		return
	groupes[k] = groupes.get(k, []).filter(func(p): return p in camp.gens.gens and p.obeit())   # sans ceux qui sont morts ou installés
	if groupes[k].is_empty():
		return
	choisir(groupes[k], maj)
	var t := Time.get_ticks_msec()
	if _dernier_groupe[0] == k and t - _dernier_groupe[1] < DOUBLE_MS:
		centrer_choix()
	_dernier_groupe = [k, t]


func groupe_de(p) -> int:
	for k in groupes:
		if p in groupes[k]:
			return k
	return -1


func groupes_a_ecrire() -> Dictionary:
	var d := {}
	for k in groupes:
		d[str(k)] = groupes[k].map(func(p): return p.n)
	return d


func lire_groupes(d: Dictionary) -> void:
	for k in d:
		groupes[int(k)] = camp.gens.gens.filter(func(p): return d[k].any(func(n): return int(n) == p.n))


# --- Événements ------------------------------------------------------------------------------

func _unhandled_input(ev: InputEvent) -> void:
	if not _actif():
		return
	if ev is InputEventMouseMotion:
		_souris = ev.position
		if _glisse_molette:
			var a: Vector2 = camp.sol_vise(ev.position - ev.relative)
			var b: Vector2 = camp.sol_vise(ev.position)
			if a != Vector2.INF and b != Vector2.INF:
				camp.vise_but += (a - b).limit_length(camp.dist)
				camp.centrer(camp.vise_but, true)
		if _debut != Vector2.INF and _debut.distance_to(_souris) > SEUIL:
			_rectangle = true
	elif ev is InputEventMouseButton:
		_souris = ev.position
		match ev.button_index:
			MOUSE_BUTTON_LEFT:
				if _trace != Vector2.INF and not ev.pressed:
					_tracer(ev.position, ev.shift_pressed)
				elif pose != "":
					if ev.pressed and (pose == "palissade" or pose in VOIRIE or pose in ZONAGE) and camp.sol_vise(ev.position) != Vector2.INF:
						_trace = camp.village.caler(camp.sol_vise(ev.position))
					elif ev.pressed and not pose in VOIRIE and not pose in ZONAGE:
						_poser(ev.position, ev.shift_pressed)
				elif ev.pressed:
					_debut = ev.position
					_rectangle = false
				elif _debut != Vector2.INF:
					_relacher(ev.shift_pressed, ev.ctrl_pressed)
			MOUSE_BUTTON_RIGHT:
				if ev.pressed:
					ordre_ici(ev.position, ev.shift_pressed, ev.ctrl_pressed)
			MOUSE_BUTTON_MIDDLE:
				_glisse_molette = ev.pressed
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if ev.pressed:
					var f: float = ev.factor if ev.factor > 0.0 else 1.0
					camp.approcher(f if ev.button_index == MOUSE_BUTTON_WHEEL_UP else -f, ev.position)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if _touche(ev):
			get_viewport().set_input_as_handled()


func _relacher(maj: bool, ctrl: bool) -> void:
	if _rectangle:
		_rect(maj)
	else:
		_clic(_debut, maj, ctrl)
	_debut = Vector2.INF
	_rectangle = false


## Un bouton relâché au-dessus d'un panneau termine quand même le rectangle.
func _input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_MIDDLE:
		_glisse_molette = false
	if ev is InputEventMouseButton and not ev.pressed and _debut != Vector2.INF and ev.button_index == MOUSE_BUTTON_LEFT and get_viewport().gui_get_hovered_control() != null:
		_souris = ev.position
		_relacher(ev.shift_pressed, ev.ctrl_pressed)
	elif ev is InputEventMouseButton and not ev.pressed and _trace != Vector2.INF and ev.button_index == MOUSE_BUTTON_LEFT and get_viewport().gui_get_hovered_control() != null:
		_tracer(ev.position, ev.shift_pressed)
	elif ev is InputEventMouseMotion and (_debut != Vector2.INF or _trace != Vector2.INF):
		_souris = ev.position


## Chiffres et point : à leur place sur le clavier, français ou non. Lettres : celles imprimées.
func _touche(ev: InputEventKey) -> bool:
	var ph := ev.physical_keycode
	var c := ev.keycode
	if grille:   # la touche suivante prend une case, ou renonce
		grille = false
		if camp.hud.ordres.prendre(ph):
			return true
		if c == KEY_ESCAPE or c == KEY_B:
			camp.hud.ordres.fermer()
			return true
	if ph >= KEY_0 and ph <= KEY_9:
		_groupe(ph - KEY_0, ev.ctrl_pressed, ev.shift_pressed)
	elif ev.ctrl_pressed or ev.alt_pressed:
		return false
	elif ph == KEY_PERIOD:
		oisif(ev.shift_pressed)
	elif c == KEY_PERIOD:
		oisif()
	elif c == KEY_ESCAPE:
		if _debut != Vector2.INF:
			_debut = Vector2.INF
			_rectangle = false
		elif _trace != Vector2.INF:
			_trace = Vector2.INF
		elif pose != "":
			pose = ""
		elif camp.hud.ordres.fermer():
			pass
		elif choix.is_empty() and objet.is_empty():
			camp.hud.ouvrir_pause()
		else:
			choix.clear()
			objet = {}
	elif c == KEY_X:
		arreter()
	elif c == KEY_R:
		if not choix.is_empty():
			agir({"genre": "tente", "n": -1})
	elif c == KEY_B:
		grille = camp.hud.ordres.lettrer()
	elif c == KEY_C:
		tracer_des_routes(pose != "route")
	elif c == KEY_V and camp.village.age >= 3:
		zoner()
	elif c == KEY_T:
		camp.hud.ouvrir_arbre()
	elif c == KEY_G:
		camp.gestion.ouvrir()
	elif c == KEY_DELETE:
		retirer()
	elif c == KEY_H:
		tente()
	elif c == KEY_SPACE:
		centrer_choix()
	elif c == KEY_P or c == KEY_PAUSE:
		camp.pause = not camp.pause
	elif c == KEY_F1 or c == KEY_F2 or c == KEY_F3:
		camp.regler_vitesse(camp.VITESSES[c - KEY_F1])
	elif c == KEY_F10:
		camp.hud.ouvrir_pause()
	else:
		return false
	return true


## Vue : flèches ou ZQSD, bords de l'image, A et E pour tourner. À chaque image.
func suivre(dt: float) -> void:
	choix = choix.filter(func(p): return p in camp.gens.gens and p.obeit())
	if not objet.is_empty() and (place_objet(objet) == Vector2.INF or (objet.genre == "cerf" and camp.monde.animal(objet.n).mort)):
		var a: Dictionary = camp.monde.animal(objet.n) if objet.genre == "cerf" else {}
		objet = {"genre": "viande", "n": a.gisement} if not a.is_empty() and camp.monde.gisements.has(a.gisement) else {}
	if ouvriers().is_empty() and not pose in VOIRIE and not pose in ZONAGE:
		pose = ""
	if pose != "palissade" and not pose in VOIRIE and not pose in ZONAGE:
		_trace = Vector2.INF
	_ligne = []
	var ici: Vector2 = camp.sol_vise(_souris) if pose != "" and _actif() else Vector2.INF
	if ici == Vector2.INF or not pose in VOIRIE:
		_troncon = []
		_troncon_vu = ""
	if ici == Vector2.INF or not pose in ZONAGE:
		_zone = []
		_zone_vu = ""
	if ici == Vector2.INF:
		camp.dessin.projeter("", Vector2.ZERO, false)
	elif pose in VOIRIE:
		_tendre_route(ici)
		camp.dessin.projeter("", Vector2.ZERO, false)
	elif pose in ZONAGE:
		_tendre_zone(ici)
		camp.dessin.projeter("", Vector2.ZERO, false)
	elif pose == "palissade":
		_tendre(camp.village.caler(ici))
		camp.dessin.projeter("", Vector2.ZERO, false)
	else:
		ici = camp.village.caler(ici, pose)
		camp.dessin.projeter(pose, ici, _pourquoi_pas(pose, ici) == "", _loin_des_routes(pose, ici))
	camp.dessin.projeter_ligne(_ligne)
	camp.dessin.routes.projeter(_troncon, pose == "effacer" or not _troncon_bon)
	queue_redraw()
	_zone_ici = ""
	_equipe_ici = Vector2.INF
	if not _actif():
		_montrer_zones(dt)
		survol = {}
		grille = false
		_glisse_molette = false
		return
	var d := Vector2.ZERO
	for e in [[KEY_LEFT, KEY_A, Vector2.LEFT], [KEY_RIGHT, KEY_D, Vector2.RIGHT], [KEY_UP, KEY_W, Vector2.UP], [KEY_DOWN, KEY_S, Vector2.DOWN]]:
		if (Input.is_physical_key_pressed(e[0]) or (Input.is_physical_key_pressed(e[1]) and not grille)) and not Input.is_key_pressed(KEY_CTRL):
			d += e[2]
	var vue := get_viewport_rect().size
	var m := get_viewport().get_mouse_position()
	if d == Vector2.ZERO and DisplayServer.get_name() != "headless" and DisplayServer.window_is_focused() and Rect2(Vector2.ZERO, vue).has_point(m) and not _glisse_molette:
		d = Vector2(float(m.x > vue.x - BORD) - float(m.x < BORD), float(m.y > vue.y - BORD) - float(m.y < BORD))
	if d != Vector2.ZERO:
		camp.glisser(d.limit_length(1.0) * GLISSE, dt)
	var tour := float(Input.is_physical_key_pressed(KEY_E)) - float(Input.is_physical_key_pressed(KEY_Q))
	camp.lacet_but += tour * 1.6 * dt
	survol = {} if get_viewport().gui_get_hovered_control() != null or _rectangle or pose != "" else sous(_souris, not choix.is_empty())
	if survol.is_empty() and pose == "" and not choix.is_empty() and get_viewport().gui_get_hovered_control() == null and not _rectangle:
		var q: Vector2 = camp.sol_vise(_souris)
		_zone_ici = _zone_pour(q, Input.is_key_pressed(KEY_CTRL)) if q != Vector2.INF else ""
		_equipe_ici = q
	_montrer_zones(dt)


## Les zones se voient bien quand on les trace, quand on en a choisi une, ou quand on peut s'y installer.
func _montrer_zones(dt: float) -> void:
	var type: String = ZONAGE.get(pose, _zone_ici if _zone_ici != "" else (objet.type if objet.get("genre", "") == "zone" else ""))
	camp.dessin.zones.montrer(pose in ZONAGE or type != "", type, dt)
	camp.dessin.zones.projeter(_zone if _trace != Vector2.INF else [], ZONAGE.get(pose, ""), _zone_lots)


# --- Dessin ------------------------------------------------------------------------------------

func _draw() -> void:
	if camp == null or not camp._booted:
		return
	var raid: bool = camp.combat.en_cours()
	for p in camp.gens.gens:
		if p in choix or survol.get("personne") == p or (raid and p.vie < camp.village.vie_max(p)):
			_jauge(p, camp.village.vie_max(p), VIE)
			_numero(p)
		if p in choix and not p.file.is_empty():
			_file(p)
	for x in camp.combat.pillards:   # toujours : le rouge les distingue des gens du village
		_jauge(x, x.plein(), ENNEMI)
	for b in camp.village.batiments.values():
		if b.has("pv"):
			_barre(b, b.pv / camp.combat.mur_plein(b), VIE)
			continue
		if not b.fini:
			if b.type != "palissade" or b.fait > 0.0:   # une ligne en a des dizaines : seulement celles où l'on travaille
				_barre(b, b.fait, Kit.IVOIRE)
			continue
		var urgence: Dictionary = camp.village.equipes.chez(b)
		if not urgence.is_empty():
			_alerte(b, urgence)
			continue
		var signe := il_manque(b)
		if signe != "":
			_signe(b, signe)
		if not camp.village.en_service(b):
			continue
		var rangs: Array = camp.village.en_cours(b)
		for k in rangs.size():
			_barre(b, b.file[rangs[k]].t / camp.village.duree_de(b.file[rangs[k]]), Kit.LIMBE, k)
	for m in camp.combat.repaire.pieces.values():
		if m.vie < Repaire.plein(m) or objet == {"genre": "repaire", "n": m.n}:
			_barre_a(m.pos, (5.2 if m.type == "maison" else 3.2) * (1.6 if camp.combat.repaire.pierre else 1.0), m.vie / Repaire.plein(m), ENNEMI)
	var source := _d_ou_l_on_vient()
	if source.get("ralliement", {}).has("pos"):
		_trait([camp.village.centre(source), source.ralliement.pos])
	if _rectangle:
		var r := Rect2(_debut, Vector2.ZERO).expand(_souris).abs()
		draw_rect(r, Color(Kit.LIMBE, 0.1))
		draw_rect(r, Color(Kit.IVOIRE, 0.9), false, 2.0)


## Points de vie au-dessus de la tête, de quelqu'un du village ou d'un pillard.
func _jauge(p, plein: float, col: Color) -> void:
	var r := _place_jauge(p)
	if r.size.x > 0.0:
		draw_rect(r.grow(1.5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(p.vie / plein, 0.0, 1.0), r.size.y)), col)


func _place_jauge(p) -> Rect2:
	var ou: Vector2 = p.pos
	var haut := 2.05
	if p is Gens.Personne and p.equipe != "":
		ou = camp.dessin.equipes.ou(p)
		haut = 3.0 if camp.dessin.equipes.en_voiture(p) else haut
	elif p is Gens.Personne:
		haut = 2.9 if camp.combat.siege(p) else (3.3 if p.arme == "chevalier" else haut)
	var tete := Vector3(ou.x, camp.hauteur(ou) + haut, ou.y)
	if camp._cam.is_position_behind(tete):
		return Rect2()
	var l := clampf(2300.0 / camp.dist, 26.0, 64.0)
	return Rect2(camp._cam.unproject_position(tete) - Vector2(l * 0.5, 7.0), Vector2(l, 6.0))


## Numéro du groupe, à droite de ses points de vie.
func _numero(p) -> void:
	var r := _place_jauge(p)
	var l := r.size.x
	var g := groupe_de(p)
	if g >= 0 and l > 0.0:
		draw_string_outline(Kit.police("fort"), r.position + Vector2(l + 6.0, 9.0), str(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Color.BLACK)
		draw_string(Kit.police("fort"), r.position + Vector2(l + 6.0, 9.0), str(g), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Kit.IVOIRE)


## Avancement d'un chantier ou d'une recherche, au-dessus du bâtiment.
func _barre(b: Dictionary, part: float, col: Color, rang := 0) -> void:
	_barre_a(camp.village.centre(b), camp.village.infos(b).haut + 1.2, part, col, rang)


func _barre_a(c: Vector2, haut: float, part: float, col: Color, rang := 0) -> void:
	var m := Vector3(c.x, camp.hauteur(c) + haut, c.y)
	if camp._cam.is_position_behind(m):
		return
	var e: Vector2 = camp._cam.unproject_position(m)
	var l := clampf(5200.0 / camp.dist, 44.0, 130.0)
	var r := Rect2(e - Vector2(l * 0.5, 4.0 + 14.0 * rang), Vector2(l, 8.0))
	draw_rect(r.grow(2.0), Color(0, 0, 0, 0.7))
	draw_rect(Rect2(r.position, Vector2(l * clampf(part, 0.0, 1.0), 8.0)), col)


## L'image de ce qui manque à un bâtiment terminé : la route, quelqu'un, de quoi manger ; vide s'il ne manque rien.
func il_manque(b: Dictionary) -> String:
	if not camp.village.en_service(b):
		return "road" if b.get("chez", 0) == 0 else ""
	if Zones.vide(b):
		return "groupe"
	return "epi" if b.get("nourri", 1.0) < 0.5 else ""


## Ce qui manque à ce bâtiment, barré, au-dessus de lui : une route qui le touche, quelqu'un, ou de quoi manger.
func _signe(b: Dictionary, icone: String) -> void:
	var c: Vector2 = camp.village.centre(b)
	var m := Vector3(c.x, camp.hauteur(c) + camp.village.infos(b).haut + 1.0, c.y)
	if camp._cam.is_position_behind(m):
		return
	var e: Vector2 = camp._cam.unproject_position(m)
	var r := clampf(1100.0 / camp.dist, 11.0, 24.0)
	draw_circle(e, r, Color(0.09, 0.07, 0.06, 0.88), true, -1.0, true)
	draw_circle(e, r, Kit.MAUVAIS, false, maxf(r * 0.13, 2.0), true)
	var cote := roundi(r * 1.15)
	var ic: Texture2D = camp._fx.icon(icone, cote, Kit.IVOIRE)
	if ic:
		draw_texture(ic, e - Vector2.ONE * cote * 0.5)
	draw_line(e + Vector2(-0.68, 0.68) * r, e + Vector2(0.68, -0.68) * r, Kit.MAUVAIS, maxf(r * 0.13, 2.0), true)


## Ce qui se passe ici, et le temps qu'il reste pour l'arrêter : l'anneau se vide.
func _alerte(b: Dictionary, i: Dictionary) -> void:
	var c: Vector2 = camp.village.centre(b)
	var m := Vector3(c.x, camp.hauteur(c) + camp.village.infos(b).haut + 1.6, c.y)
	if camp._cam.is_position_behind(m):
		return
	var e: Vector2 = camp._cam.unproject_position(m)
	var r := clampf(1500.0 / camp.dist, 15.0, 30.0)
	var bord := maxf(r * 0.18, 3.0)
	draw_circle(e, r, Color(0.09, 0.07, 0.06, 0.92), true, -1.0, true)
	draw_circle(e, r, Color(ENNEMI, 0.3), false, bord, true)
	var part: float = camp.village.equipes.reste(i) / float(Age6.INCIDENTS[i.genre].s)
	draw_arc(e, r, -PI * 0.5, -PI * 0.5 + TAU * clampf(part, 0.0, 1.0), 32, ENNEMI, bord, true)
	var cote := roundi(r * 1.25)
	var ic: Texture2D = camp._fx.icon(Age6.INCIDENTS[i.genre].icone, cote, Kit.IVOIRE)
	if ic:
		draw_texture(ic, e - Vector2.ONE * cote * 0.5)


## Ordres à la suite : une ligne d'étape en étape.
func _file(p) -> void:
	var pts := [p.pos]
	for o in [p.ordre] + p.file:
		if o.has("pos"):
			pts.append(o.pos)
	_trait(pts)


func _trait(pts: Array) -> void:
	var avant := Vector2.INF
	for q in pts:
		var m := Vector3(q.x, maxf(camp.hauteur(q), camp.WATER_Y) + 0.1, q.y)
		if camp._cam.is_position_behind(m):
			avant = Vector2.INF
			continue
		var e: Vector2 = camp._cam.unproject_position(m)
		if avant != Vector2.INF:
			draw_dashed_line(avant, e, Color(Kit.IVOIRE, 0.55), 2.0, 9.0)
			draw_circle(e, 5.0, Color(Kit.IVOIRE, 0.9))
		avant = e
