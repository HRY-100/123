extends RefCounted
## Forçages pour les tests v11 (intervention I-00-03, plan de tests §2.2) : imposer un état
## sans passer par l'interface. Chaque fonction ne fait qu'appeler des fonctions existantes du jeu.
## Utilisation : const Forcer = preload("res://outils/tests/forcer.gd")


## Avance d'un jour simulé sans attendre le temps réel : toutes les étapes du jour, dans
## l'ordre de l'horloge, et la fin de mois le dernier jour du mois (sim_clock.run_days, I-01-02).
static func jour(g) -> void:
	g._clock.run_days(1)


static func jours(g, n: int) -> void:
	for k in n:
		jour(g)


## Premier bâtiment du type demandé (ou -1).
static func premier(g, kind: int) -> int:
	for id in g._bld.keys():
		if int(g._bld[id].kind) == kind:
			return id
	return -1


## Fermeture immédiate de l'entreprise du bâtiment (I-03-03 : le local devient vacant, sans
## repreneur immédiat ; avant, comportement de la révision 17).
static func faillite(g, id: int) -> void:
	if g._economy:
		g._economy.bankrupt(id)


## Dégâts sur un bâtiment (points de vie), par la fonction existante _hurt (city_life.gd:699).
static func degats(g, id: int, montant: float) -> void:
	if g._bld.has(id):
		g._hurt(g._bld[id], montant)


## Solde de la caisse, par le grand livre (I-01-06), catégorie « ajustement ».
static func argent(g, montant: float) -> void:
	g._ledger.post("ajustement", montant - float(g._money))


## Taux d'impôt d'une zone, par la commande existante _change_tax (city_life.gd:848).
## I-08-01 : le taux voté ne s'applique qu'à la clôture du mois ; le forçage l'applique tout de suite.
static func impot(g, zone: int, taux: int) -> void:
	g._change_tax(zone, taux - int(g._tax_vote[zone]))
	g._apply_tax_votes()
