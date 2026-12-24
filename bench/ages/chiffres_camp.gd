extends "res://bench/gestion/releve.gd"
## Les chiffres du camp pour Gestion : ce que chacun vaut maintenant, et sa valeur à la fin de chaque
## jour. Aucune règle du jeu ici, seulement ce qu'en disent gens.gd et village.gd.

const Monde := preload("res://bench/ages/monde.gd")
const Age2 := preload("res://bench/ages/age2.gd")
const Lieux := preload("res://bench/gestion/memoire_lieux.gd")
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
	"passage": ["", "Conditions remplies pour l'Âge II", "n", [], true, "", "Trois conditions, et l'une des deux voies : les champs ou l'élevage.", ""],
}

var camp
var F := {}                # FICHES, avec les mots de l'âge en cours
var lieux := Lieux.new()
var hist := {}             # chiffre → une valeur par jour fini, la dernière au jour _fini
var rapporte := {}         # ressource → rapporté aujourd'hui
var hier := {}
var _fini := 0             # dernier jour relevé
var _actes: Array = []     # [jour, type de bâtiment, nombre]


func _init(c) -> void:
	camp = c
	F = FICHES.duplicate(true)
	if camp.village.age > 1:
		for id in F:
			for i in [1, 6]:
				F[id][i] = str(F[id][i]).replace(" camp", " village").replace("une ferme leur fait donner du lait", "un enclos d'élevage leur fait donner du lait, de la laine")
		F.personnes[6] = F.personnes[6].replace("60", str(camp.village.population_max()))
		F.pierre[6] = "Elle sert à bâtir, et à fabriquer les chariots."
		F.bois[6] = "Il sert à bâtir, à rechercher des évolutions et à cuire les poteries."
	fiches = F
	_remettre()


func _remettre() -> void:
	for r in [Monde.RES_NOURRITURE, Monde.RES_BOIS, Monde.RES_PIERRE]:
		rapporte[r] = 0


func aujourd_hui() -> int:
	return camp.jour()


func valeur(id: String) -> float:
	var v = camp.village
	match id:
		"personnes": return camp.gens.gens.size()
		"oisifs": return camp.gens.sans_ouvrage().size()
		"places": return maxi(0, v.logements() - camp.gens.gens.size())
		"nourriture", "bois", "pierre": return camp.gens.stock[id]
		"distance": return camp.gestion.distance_moyenne()
		"betes": return camp.monde.animaux.filter(func(a): return a.lieu != 0 and not a.mort).size()
		"champs": return v.actifs("parcelles").size()
		"evolutions": return v.combien_acquises()
		"passage": return passage()
	return 0.0


## Conditions remplies, sur 4 : les trois obligatoires, et l'une des deux voies.
func passage() -> int:
	var c: Array = camp.village.conditions()
	return int(c[0][1]) + int(c[1][1]) + int(c[2][1]) + int(c[3][1] or c[4][1])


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
	return {"fini": _fini, "hist": h, "actes": _actes, "rapporte": rapporte, "hier": hier, "lieux": lieux.ecrire()}


## Absent d'un camp plus ancien, ou abîmé : le suivi commence à sa réouverture.
func relire(d: Variant) -> void:
	if not d is Dictionary:
		return
	var h: Dictionary = _comme(d.get("hist"), {})
	var a: Array = _comme(d.get("actes"), [])
	_fini = int(_comme(d.get("fini"), 0.0))
	for id in h:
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
