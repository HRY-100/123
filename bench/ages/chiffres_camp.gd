extends "res://bench/gestion/releve.gd"
## Les chiffres du camp pour Gestion : ce que chacun vaut maintenant, et sa valeur à la fin de chaque
## jour. Aucune règle du jeu ici, seulement ce qu'en disent gens.gd et village.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Lieux := preload("res://bench/gestion/memoire_lieux.gd")
const Village := preload("res://bench/ages/village.gd")
const JOURS := 400        # jours gardés [PI]

## Les seuils sont proposés [PI] ; 30 m est la distance de la règle de l'arbre des âges.
const FICHES := {
	"personnes": ["", "Personnes au camp", "n", [], true, "", "Le camp compte 60 personnes au plus, pour l'instant.", ""],
	"oisifs": ["", "Personnes sans ouvrage", "n", [0, 2], false, "", "Une personne sans ouvrage ne rapporte rien.", ""],
	"places": ["", "Places libres pour dormir", "n", [1, 0], true, "", "Sans place libre, personne ne peut rejoindre le camp.", ""],
	"nourriture": ["", "Nourriture en réserve", "n", [], true, "", "Elle sert à faire venir des personnes et à rechercher des évolutions.", ""],
	"bois": ["", "Bois en réserve", "n", [], true, "", "Il sert à bâtir et à rechercher des évolutions.", ""],
	"pierre": ["", "Pierre en réserve", "n", [], true, "", "Elle sert à bâtir l'atelier, la hutte, le garde-manger, la ferme et le grenier.", ""],
	"distance": ["", "Chemin moyen jusqu'au dépôt", "d", [30, 45], false, "objectif 30 m", "Plus le dépôt est près, plus une personne rapporte. À 30 m, elle fait environ 20 unités par minute.", ""],
	"betes": ["", "Bêtes au camp", "n", [], true, "", "Capturées dans un enclos, elles y deviennent apprivoisées ; une ferme leur fait donner du lait et des petits.", ""],
	"champs": ["", "Champs en service", "n", [], true, "", "Deux personnes préparent un champ, attendent qu'il pousse, puis rapportent son grain.", ""],
	"evolutions": ["", "Évolutions acquises", "n", [], true, "", "Chaque évolution change une règle du camp ou ouvre un bâtiment.", ""],
	"zones": ["", "Habitants installés dans les zones", "n", [], true, "", "Un travailleur s'y installe avec sa famille : il vit de son métier, ne se dirige plus et paie l'impôt.", ""],
	"passage": ["", "Conditions remplies pour l'âge suivant", "n", [], true, "", "Trois conditions, et l'une des deux voies : les champs ou l'élevage.", ""],
}

## Le camp, puis le village, puis la cité, dans les phrases ci-dessus.
const LIEUX := [[], [], [[" camp", " village"]], [["Le camp", "La cité"], [" au camp", " dans la cité"], [" le camp", " la cité"], [" du camp", " de la cité"]],
	[["Le camp", "La ville"], [" au camp", " dans la ville"], [" le camp", " la ville"], [" du camp", " de la ville"]]]

var camp
var age := 1               # celui de ces chiffres
var F := {}                # FICHES, avec les mots de l'âge en cours
var lieux := Lieux.new()
var hist := {}             # chiffre → une valeur par jour fini, la dernière au jour _fini
var rapporte := {}         # ressource → rapporté aujourd'hui
var hier := {}
var _fini := 0             # dernier jour relevé
var _actes: Array = []     # [jour, type de bâtiment, nombre]


func _init(c) -> void:
	camp = c
	age = camp.village.age
	F = FICHES.duplicate(true)
	if age > 1:
		for id in F:
			for i in [1, 6]:
				for m in LIEUX[mini(age, 4)]:
					F[id][i] = str(F[id][i]).replace(m[0], m[1])
				F[id][i] = str(F[id][i]).replace("une ferme leur fait donner du lait", "un enclos d'élevage leur fait donner du lait, de la laine")
		F.personnes[6] = F.personnes[6].replace("60", str(camp.village.population_max()))
		F.pierre[6] = "Elle sert à bâtir, à paver et à rechercher des évolutions." if age >= 3 else "Elle sert à bâtir, et à fabriquer les chariots."
		F.passage[6] = ["Trois conditions, et deux des quatre savoirs au choix.", "Trois conditions, deux des quatre autres au choix, et une crise à traverser.", "Trois conditions, et deux des quatre autres au choix."][clampi(age, 2, 4) - 2]
		F.bois[6] = "Il sert à bâtir, à rechercher des évolutions et à cuire les poteries." if age < 4 else "Il sert à bâtir, à rechercher des évolutions, aux ateliers et aux navires."
	nommer()
	fiches = F
	_remettre()


## Le fer de l'Âge V ; puis l'acier et le charbon de l'Âge VI, dès qu'on les connaît.
func nommer() -> void:
	if Village.fer:
		F.pierre[1] = ("Acier" if Village.acier else "Fer") + " en réserve"
		F.pierre[6] = "Il sert à bâtir, à paver, à rechercher des évolutions et à refaire les rues."
	if Village.charbon:
		F.bois[1] = "Charbon en réserve"
		F.bois[6] = "Il fait tourner les machines, et sert à bâtir et aux navires. Le bois coupé y va aussi, en charbon de bois."


func _remettre() -> void:
	for r in [Monde.RES_NOURRITURE, Monde.RES_BOIS, Monde.RES_PIERRE]:
		rapporte[r] = 0


func aujourd_hui() -> int:
	return camp.jour()


func valeur(id: String) -> float:
	var v = camp.village
	match id:
		"personnes": return camp.gens.nombre()
		"oisifs": return camp.gens.sans_ouvrage().size()
		"places": return maxi(0, v.logements() - v.a_loger())
		"zones": return v.zones.familles() + camp.gens.chez_eux()
		"nourriture", "bois", "pierre": return camp.gens.stock[id]
		"distance": return camp.gestion.distance_moyenne()
		"betes": return camp.monde.animaux.filter(func(a): return a.lieu != 0 and not a.mort).size()
		"champs": return v.actifs("parcelles").size()
		"evolutions": return v.combien_acquises()
		"passage": return passage()
	return 0.0


## Conditions remplies : les obligatoires, et celles au choix dans la limite de ce qu'il en faut.
func passage() -> int:
	var remplies: Array = camp.village.conditions().filter(func(c): return c.rempli)
	var choix := remplies.filter(func(c): return c.choix).size()
	return remplies.size() - choix + mini(choix, Village.VOIES.get(age, 0))


func passage_sur() -> int:
	return camp.village.conditions().filter(func(c): return not c.choix).size() + int(Village.VOIES.get(age, 0))


func serie(id: String) -> PackedFloat32Array:
	var o: PackedFloat32Array = hist.get(id, PackedFloat32Array()).duplicate()
	o.append(valeur(id))
	return o


func actes() -> Array:
	return _actes


func nom_acte(quoi: Variant) -> String:
	return camp.village.forme(quoi).nom


## Le jour j vient de finir.
func finir_jour(j: int, valeurs: Dictionary) -> void:
	if j <= _fini:
		return
	for id in F:
		var h: PackedFloat32Array = hist.get(id, PackedFloat32Array())
		h.append(valeur(id))
		if h.size() > JOURS:
			h = h.slice(h.size() - JOURS)
		hist[id] = h
	_fini = j
	hier = rapporte.duplicate()
	_remettre()
	lieux.noter(j, valeurs, camp.village.batiments.keys())


func evenement(quoi: String, d: Dictionary) -> void:
	match quoi:
		"depot": rapporte[d.res] += int(d.garde)
		"bati" when Age3.LOGIS.has(d.b.type) or d.b.get("chez", 0) > 0: pass   # les habitants bâtissent chez eux
		"bati":
			if not _actes.is_empty() and _actes[-1][0] == aujourd_hui() and _actes[-1][1] == d.b.type:
				_actes[-1][2] += 1
			else:
				_actes.append([aujourd_hui(), d.b.type, 1])


# --- Sauvegarde -----------------------------------------------------------------------------

func garder() -> Dictionary:
	var h := {}
	for id in hist:
		h[id] = Array(hist[id]).map(func(x): return snappedf(x, 0.1))
	return {"age": age, "fini": _fini, "hist": h, "actes": _actes, "rapporte": rapporte, "hier": hier, "lieux": lieux.ecrire()}


## Absent d'un camp plus ancien, ou abîmé : le suivi commence à sa réouverture.
func relire(d: Variant) -> void:
	if not d is Dictionary:
		return
	var h: Dictionary = _comme(d.get("hist"), {})
	var a: Array = _comme(d.get("actes"), [])
	_fini = int(_comme(d.get("fini"), 0.0))
	for id in h:
		if id == "passage" and int(_comme(d.get("age"), 1.0)) != age:   # les conditions ont changé avec l'âge
			continue
		if F.has(id) and h[id] is Array and h[id].all(func(x): return x is float):
			hist[id] = PackedFloat32Array(h[id])
	for x in a:
		if x is Array and x.size() == 3 and Age2.BATIMENTS.has(str(x[1])):
			_actes.append([int(x[0]), str(x[1]), int(x[2])])
	var r: Dictionary = _comme(d.get("rapporte"), {})
	for k in rapporte:
		rapporte[k] = int(r.get(k, 0))
	r = _comme(d.get("hier"), {})
	for k in r:
		if rapporte.has(k):
			hier[k] = int(r[k])
	lieux.relire(_comme(d.get("lieux"), {}))


static func _comme(x: Variant, sinon: Variant) -> Variant:
	return x if typeof(x) == typeof(sinon) else sinon
