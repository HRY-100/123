extends RefCounted
## La crise que traverse la cité pour passer à l'Âge IV. Elle commence quand on lance la recherche, tirée au sort :
## mauvaise récolte, commerce coupé ou grand raid. Tenue, la recherche va à son terme ; perdue, la recherche
## s'arrête, son prix est rendu et l'on recommence quand on veut. Sans affichage. Les nombres sont dans age4.gd.

const Age := preload("res://bench/ages/age1.gd")
const Age3 := preload("res://bench/ages/age3.gd")
const Age4 := preload("res://bench/ages/age4.gd")

var village                            # village.gd
var genre := ""                        # celle du moment ; vide : aucune
var reste := 0.0                       # secondes avant la fin ; avant l'arrivée des pillards pour un grand raid
var manque := 0.0                      # secondes passées sans pain ou sans argent ; elles s'effacent quand il revient
var tenue := false                     # traversée, pour la recherche en cours
var caravane := false                  # l'une d'elles a pris la route pendant la crise
var tombe := false                     # le centre administratif, pendant un grand raid
var _du := 0.0


func en_cours() -> bool:
	return genre != ""


## Celles qui peuvent venir : le repaire détruit, plus un pillard ne viendra jamais.
func possibles() -> Array:
	return Age4.CRISES.keys().filter(func(c): return c != "pillards" or not village.gens.combat.repaire.detruit)


func commencer(quoi := "") -> void:
	var l := possibles()
	genre = quoi if quoi != "" else l[village.monde.alea.randi() % l.size()]
	tenue = false
	caravane = false
	manque = 0.0
	_du = 0.0
	reste = Age.JOUR * (Age4.ALERTE_J if genre == "pillards" else Age4.CRISE_J)
	tombe = false
	if genre == "recolte":   # ce qui est déjà mûr en souffre aussi
		for b in village.batiments.values():
			if b.type == "parcelles" and b.phase == "mure":
				b.grain = maxf(1.0, floorf(b.grain * Age4.MOISSON))
			elif Age3.LOGIS.has(b.type) and b.nourri < 0.5:   # la réserve s'ouvre d'abord à ceux qui ont déjà faim
				var repas: float = Age3.REPAS * b.membres
				b.nourri = secourir(repas) / repas if repas > 0.0 else 1.0
	village._dire("crise", {"genre": genre})


## Récolte d'un champ, par rapport à une bonne année.
func moisson() -> float:
	return Age4.MOISSON if genre == "recolte" else 1.0


## La seule cité que l'on atteint encore, commerce coupé : l'alliée, sinon la plus proche.
func joignable(vers: String) -> bool:
	return genre != "commerce" or vers == (village.cite.allie if village.cite.allie != "" else Age3.VOISINES.keys()[0])


## Une caravane part ou rentre.
func circule() -> void:
	caravane = caravane or en_cours()


## Le marché est vide : pendant une mauvaise récolte, la réserve nourrit la ville. Rend ce qu'elle donne.
func secourir(faut: float) -> float:
	if genre != "recolte" or faut <= 0.0:
		return 0.0
	_du += faut
	var veut := int(_du)
	_du -= veut
	var n := mini(veut, village.gens.stock.nourriture)
	village.gens.stock.nourriture -= n
	return maxf(0.0, faut - (veut - n))


## Part des habitants installés dont le dernier repas a manqué.
func affames() -> float:
	var tous := 0
	var faim := 0
	for b in village.batiments.values():
		if Age3.LOGIS.has(b.type) and b.fini:
			tous += int(b.membres)
			faim += int(b.membres) if b.nourri < 0.5 else 0
	return float(faim) / tous if tous > 0 else 0.0


func avancer(dt: float) -> void:
	if not en_cours():
		return
	var mal := false
	match genre:
		"pillards":
			_assieger(dt)
			return
		"recolte":
			mal = affames() > Age4.FAMINE
		"commerce":
			_du += village.habitants() * Age4.SOLDE * dt / Age.JOUR
			var n := mini(int(_du), village.gens.stock["or"])
			village.gens.stock["or"] -= n
			_du -= n
			mal = _du >= 1.0
			_du = minf(_du, 1.0)
	manque = maxf(0.0, manque + (dt if mal else -dt))
	reste -= dt
	if manque >= Age4.MANQUE_J * Age.JOUR:
		_finir(false)
	elif reste <= 0.0:
		_finir(true)


## L'alerte, puis le raid ; un raid ordinaire déjà là se finit d'abord.
func _assieger(dt: float) -> void:
	var combat = village.gens.combat
	if reste > 0.0:
		reste -= dt
		return
	if not combat.en_cours() and not combat.attaquer(Age4.PILLARDS):
		reste = Age.JOUR * Age4.ALERTE_J   # aucun chemin pour eux en ce moment : ils réessaient


## Le grand raid est fini ; l'environnement de test en lance aussi hors de toute crise.
func raid_fini() -> void:
	if genre == "pillards":
		_finir(not tombe)


func _finir(gagnee: bool) -> void:
	var quoi := genre
	genre = ""
	reste = 0.0
	manque = 0.0
	tenue = gagnee and village.en_recherche(village.Age2.PASSAGE)
	if not gagnee:
		village.renoncer_au_passage()
	village._dire("crise_finie", {"genre": quoi, "tenue": gagnee})


## Ce qu'il vaut mieux avoir avant de lancer le passage : [crise, ce qu'il faut, y est-il ?].
func preparatifs() -> Array:
	var qui: int = village.habitants()
	var pain := pain_prevu()
	var or_ := ceili(qui * Age4.SOLDE * Age4.CRISE_J)
	var stock: Dictionary = village.gens.stock
	var soldats: int = village.gens.gens.filter(func(p): return p.arme != "" and not p.renfort).size()
	var o := [
		["recolte", "%s nourriture en réserve, passage payé" % village.milliers(pain), stock.nourriture - int(Age4.prix().nourriture) >= pain],
		["commerce", "%s pièces en caisse" % village.milliers(or_), stock["or"] >= or_],
		["pillards", "%d combattants, rempart fermé, contre %d pillards" % [Age4.COMBATTANTS, Age4.PILLARDS], soldats >= Age4.COMBATTANTS]]
	return o.filter(func(x): return x[0] in possibles())


## Ce que la réserve devrait donner : les repas des habitants installés, moins la moitié de leurs récoltes.
func pain_prevu() -> int:
	var bouches := 0
	for b in village.batiments.values():
		if Age3.LOGIS.has(b.type) and b.fini:
			bouches += int(b.membres)
	return ceili(bouches * Age3.REPAS * Age4.CRISE_J * (1.0 - Age4.MOISSON))


func ecrire() -> Dictionary:
	return {"genre": genre, "reste": reste, "manque": manque, "tenue": tenue, "caravane": caravane, "tombe": tombe, "du": _du}


## Absente d'une partie d'avant la version 11.
func lire(d: Dictionary) -> void:
	genre = str(d.get("genre", ""))
	reste = float(d.get("reste", 0.0))
	manque = float(d.get("manque", 0.0))
	tenue = bool(d.get("tenue", false))
	caravane = bool(d.get("caravane", false))
	tombe = bool(d.get("tombe", false))
	_du = float(d.get("du", 0.0))
