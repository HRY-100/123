extends RefCounted
## Terraformation des corps inhabitables (tout ce qui n'est pas la Terre ou une planète tellurique).
## Sans elle, la zone garde son vrai aspect : sol nu de sa carte, ni herbe, ni arbre, ciel du corps.
## Avec elle : herbe, forêts et ciel bleu, sur la planète comme dans la ville.
##
## Fiche de la planète : terra = {"tout": bool, "zones": ["face_x_y", …]}. Une zone couvre un disque
## de RAYON carrés autour du sien. Une ville du corps paie, à sa prochaine ouverture (« attente »,
## comme les routes) : celle du carré s'il y en a une, sinon la plus riche.
## Seul l'aspect change : ni le relief, ni les règles de la simulation. Prix et rayon : [PI].

const Echanges := preload("res://bench/planete/planete_echanges.gd")
const Registre := preload("res://bench/planete/planete_registre.gd")
const RAYON := 2.5
const COUT_ZONE := 25000
const COUT_PLANETE := 500000     # pour une petite lune (niveau 5) ; double à chaque niveau
const MAX_ZONES := 64


static func donnees(fiche: Dictionary) -> Dictionary:
	var t = fiche.get("terra")
	if typeof(t) != TYPE_DICTIONARY or typeof(t.get("zones")) != TYPE_ARRAY:
		return {"tout": typeof(t) == TYPE_DICTIONARY and bool(t.get("tout", false)), "zones": []}
	return {"tout": bool(t.get("tout", false)), "zones": t.zones}


static func tout(fiche: Dictionary) -> bool:
	return donnees(fiche).tout


## Centres des zones terraformées (directions).
static func centres(fiche: Dictionary, gen) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in donnees(fiche).zones:
		var a := Echanges.adr(str(k))
		if a.x >= 0 and out.size() < MAX_ZONES:
			out.append(gen.centre_carre(a.x, a.y, a.z).normalized())
	return out


## Rayon d'une zone, en mètres.
static func rayon_m(gen) -> float:
	return RAYON * gen.CARRE_M


static func terraformee(fiche: Dictionary, gen, d: Vector3) -> bool:
	if gen.habitable():
		return false
	if tout(fiche):
		return true
	for c in centres(fiche, gen):
		if c.angle_to(d.normalized()) * gen.rayon < rayon_m(gen):
			return true
	return false


static func cout(gen, planete: bool) -> int:
	return COUT_PLANETE * (1 << maxi(gen.niveau - 5, 0)) if planete else COUT_ZONE


## Argent d'une ville, moins ce qu'elle doit déjà (routes et terraformations commandées).
static func disponible(fiche: Dictionary, k: String) -> int:
	var d := int(fiche.villes[k].get("argent", 0))
	if typeof(fiche.get("attente")) == TYPE_DICTIONARY and typeof(fiche.attente.get(k)) == TYPE_DICTIONARY:
		d -= int(ceil(float(fiche.attente[k].get("routes", 0.0)) + float(fiche.attente[k].get("terra", 0.0))))
	return d


## Ville qui paie : celle du carré, sinon la plus riche du corps ; "" s'il n'y en a aucune.
static func payeur(fiche: Dictionary, ad: Vector3i, planete: bool) -> String:
	var k := Echanges.cle_v(ad)
	var vs: Dictionary = fiche.get("villes", {})
	if vs.has(k) and not planete:
		return k
	var best := ""
	var cles := vs.keys()
	cles.sort()
	for c in cles:
		if best == "" or disponible(fiche, c) > disponible(fiche, best):
			best = c
	return best


## Raison du refus, ou "" si la terraformation est possible.
static func refus(fiche: Dictionary, gen, ad: Vector3i, planete: bool) -> String:
	if gen.habitable():
		return "Ce monde est déjà habitable."
	if tout(fiche) or (not planete and terraformee(fiche, gen, gen.centre_carre(ad.x, ad.y, ad.z))):
		return "Déjà terraformé."
	if not planete and donnees(fiche).zones.size() >= MAX_ZONES:
		return "%d zones au plus : terraformez la planète entière." % MAX_ZONES
	var p := payeur(fiche, ad, planete)
	if p == "":
		return "Fondez d'abord une ville ici : c'est elle qui paiera."
	if disponible(fiche, p) < cout(gen, planete):
		return "Trésorerie insuffisante : %s dispose de %d €." % [str(fiche.villes[p].get("nom", "la ville")), disponible(fiche, p)]
	return ""


## Note la terraformation dans la fiche, sans l'écrire.
static func appliquer(fiche: Dictionary, gen, ad: Vector3i, planete: bool) -> void:
	var p := payeur(fiche, ad, planete)
	var t := donnees(fiche)
	if planete:
		t.tout = true
	else:
		t.zones.append(Echanges.cle_v(ad))
	fiche["terra"] = t
	var at := Echanges.attente(fiche, p)
	at["terra"] = float(at.get("terra", 0.0)) + float(cout(gen, planete))
