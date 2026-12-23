extends RefCounted
## Taille de l'interface. La mise en page est dessinée pour 2340 × 1080 ; elle grandit ou
## rétrécit avec la fenêtre, puis le choix du joueur s'applique. Sur un petit écran elle ne
## rétrécit plus au-delà de ce qui reste lisible : ce sont alors les panneaux qui se
## réorganisent (fenetre.gd, _adapter_hud). Dans tous les cas, la place disponible ne descend
## jamais sous VUE_MIN : la mise en page n'a pas à prévoir plus petit.

const DESSIN := Vector2(2340.0, 1080.0)
const LISIBLE := 0.55                    # échelle la plus petite [PI] : un texte de 20 fait 11 pixels
const VUE_MIN := Vector2(1200.0, 760.0)  # place garantie, en unités d'interface [PI]
const CHOIX := [0.85, 1.0, 1.2, 1.4]     # petite, normale, grande, très grande


static func facteur(fenetre: Vector2, choix := 1.0) -> float:
	if fenetre.x <= 0.0 or fenetre.y <= 0.0:
		return 1.0
	var f := clampf(minf(fenetre.x / DESSIN.x, fenetre.y / DESSIN.y), LISIBLE, 3.0) * choix
	return maxf(minf(f, minf(fenetre.x / VUE_MIN.x, fenetre.y / VUE_MIN.y)), 0.2)


static var choisie := 1.0   # dernier choix appliqué


static func appliquer(racine: Window, choix := 1.0) -> void:
	choisie = choix
	reappliquer(racine)


## Fenêtre redimensionnée : même choix, nouvelle taille.
static func reappliquer(racine: Window) -> void:
	racine.content_scale_factor = facteur(Vector2(racine.size), choisie)
