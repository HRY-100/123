extends RefCounted
## La réserve de l'Âge VI : avec les Fortifications et réserve, un habitant sur vingt prend les armes quand un raid
## arrive. Chacun laisse son travail, prend un fusil et se range devant le fort moderne ; on le dirige comme un soldat. Le
## raid fini, ou renvoyé avant, il rend son arme et reprend ce qu'il faisait. Sans affichage ; les nombres sont dans age6.gd.

const Age6 := preload("res://bench/ages/age6.gd")
const ARME := "reserviste"
const RETENUS := ["abriter", "installer", "mener", "capturer", "tirer"]   # ce que l'on n'interrompt pas

var village                              # village.gd
var d_office := true                     # elle se lève à chaque raid, sans attendre un ordre


func appeles() -> Array:
	return village.gens.gens.filter(func(p): return p.arme == ARME)


## Combien d'habitants prennent les armes.
func combien() -> int:
	return maxi(1, village.habitants() / Age6.RESERVE)


## Ceux que l'on peut appeler : les habitants installés d'abord, puis ceux que l'on dirige ; du plus proche du fort au plus loin.
func disponibles(b: Dictionary) -> Array:
	var l: Array = village.gens.gens.filter(func(p): return p.arme == "" and p.equipe == "" and not p.renfort and not p.chariot and p.bateau == 0 and p.embarque == 0 and p.prete == 0.0 and not p.ordre.get("type", "") in RETENUS)
	l.sort_custom(func(p, q): return p.pos.distance_squared_to(b.pos) < q.pos.distance_squared_to(b.pos) if (p.habitant > 0) == (q.habitant > 0) else p.habitant > 0)
	return l


## Le fort en service le plus proche de là ; vide s'il n'y en a pas.
func fort(q: Vector2) -> Dictionary:
	var mieux := {}
	for b in village.actifs("chateau") if village.chateaux.moderne() else []:
		if mieux.is_empty() or b.pos.distance_squared_to(q) < mieux.pos.distance_squared_to(q):
			mieux = b
	return mieux


## Pourquoi on ne peut pas la lever ; vide si c'est possible.
func refuse() -> String:
	if not village.sait("6C2"):
		return "Demande : " + village.nom("6C2")
	if fort(village.monde.site).is_empty():
		return "Il faut un fort moderne en service"
	if not village.gens.combat.en_cours():
		return "La réserve ne se lève qu'en cas d'alerte, quand un raid arrive"
	if appeles().size() >= combien():
		return "La réserve est déjà levée"
	return "Personne ne peut venir en ce moment" if disponibles(fort(village.monde.site)).is_empty() else ""


## L'alerte est donnée ; q : d'où vient le raid. Rend ceux qui prennent les armes : ils vont au point de ralliement
## du fort, ou devant sa porte. raid : il vient d'être annoncé.
func lever(q: Vector2, raid := false) -> Array:
	if refuse() != "":
		return []
	var b := fort(q)
	var l := disponibles(b).slice(0, combien() - appeles().size())
	for p in l:
		var o: Dictionary = p.ordre
		p.rappel = o.duplicate() if p.habitant == 0 and o.get("type", "") in village.Chateau.TRAVAUX else {}
		_armer(p, ARME)
	village.gens.arreter(l)
	village.gens.aller(l, b.ralliement.pos if b.ralliement.has("pos") else village.devant(b, 4.0))
	for p in l:
		if p.ordre.get("type", "") == "aller":   # qui croise un pillard en chemin le combat
			p.ordre["garde"] = true
			p.ordre["appel"] = true
	village._dire("reserve", {"qui": l, "b": b, "raid": raid})
	return l


## Un raid arrive de là.
func alerter(q: Vector2) -> void:
	if d_office:
		lever(q, true)


## Chacun rend son arme et rentre. Rend combien.
func renvoyer() -> int:
	var l := appeles()
	for p in l:
		_armer(p, "")
		p.formation = ""
		p.serre = false
	village.gens.arreter(l)
	for p in l:
		if not p.rappel.is_empty():
			village.gens.reprendre(p, p.rappel)
		p.rappel = {}
	if not l.is_empty():
		village._dire("reserve_rentre", {"nb": l.size()})
	return l.size()


## Il garde ses blessures en changeant de tenue.
func _armer(p, arme: String) -> void:
	var part: float = p.vie / village.vie_max(p)
	p.arme = arme
	p.vie = part * village.vie_max(p)


# --- Sauvegarde ------------------------------------------------------------------------------------------

func ecrire() -> Dictionary:
	return {"d_office": d_office}


## Absente d'une partie d'avant la version 23.
func lire(d: Dictionary) -> void:
	d_office = bool(d.get("d_office", true))
