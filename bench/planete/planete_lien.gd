extends RefCounted
## Passage de la scène de la planète à la partie CITÉ (étape 4) : la planète remplit
## « demande » puis change de scène ; le jeu la lit une fois démarré et la vide.
## demande = {graine, niveau, face, x, y, taille, nom}

static var demande := {}


## Un cran de molette. Les pavés tactiles envoient beaucoup de fractions de cran (ev.factor) :
## chacune compte pour sa part, sinon le zoom s'emballe.
static func cran(ev: InputEventMouseButton, f: float) -> float:
	return pow(f, clampf(ev.factor, 0.02, 3.0)) if ev.factor > 0.0 else f
