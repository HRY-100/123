extends RefCounted
## Fenêtres du camp : pause, commandes, et choix « reprendre ou recommencer » de l'accueil.

const Fenetre := preload("res://bench/ui/fenetre.gd")
const Kit := preload("res://bench/ui/kit.gd")

const TOUCHES := [
	["Choisir", [["Clic gauche", "Une personne"], ["Clic gauche et glisser", "Toutes celles du rectangle"], ["Double-clic, ou Ctrl + clic", "Toutes les personnes à l'écran"],
		["Maj + clic", "Ajouter ou retirer une personne"], ["Clic sur le sol, ou Échap", "Ne plus rien choisir"]]],
	["Donner un ordre", [["Clic droit sur le sol", "Aller là, en groupe"], ["Clic droit sur un arbre, un buisson, une pierre, des poissons", "Récolter, rapporter, recommencer"],
		["Clic droit sur un cerf", "Chasser, puis rapporter la viande"], ["Clic droit sur une chèvre", "La capturer si l'on sait le faire et qu'un enclos a de la place, sinon la chasser (Ctrl : la chasser)"],
		["Clic droit sur la grande tente ou un dépôt, ou R", "Rapporter ce que l'on porte (R : au plus proche)"], ["Maj + clic droit", "Ajouter un ordre à la suite"], ["X", "S'arrêter"]]],
	["Bâtir et chercher", [["Case de la grille, puis clic gauche", "Poser un bâtiment (Maj : en poser plusieurs à la suite)"], ["Clic droit ou Échap", "Renoncer à le poser"],
		["Clic droit sur un chantier", "Aider à le bâtir"], ["Clic droit sur des parcelles ou une ferme", "Y travailler"], ["Clic gauche sur un bâtiment", "Voir ses recherches et ses arrivées ; clic sur l'une d'elles : l'annuler"],
		["B, puis une lettre", "Prendre une case de la grille au clavier"], ["Clic droit, la grande tente choisie", "Là où iront les personnes qui arrivent"], ["Suppr", "Annuler le chantier ou démolir"], ["T", "Arbre de l'Âge I"]]],
	["Groupes", [["Ctrl + chiffre", "Former le groupe"], ["Chiffre", "Rappeler le groupe (deux fois : aller le voir)"], ["Maj + chiffre", "Ajouter le groupe au choix"]]],
	["Trouver", [["Touche : (point-virgule sur un clavier anglais : .)", "Personne sans ouvrage suivante (Maj : toutes)"], ["H", "La grande tente"], ["Espace", "Aller voir ce qui est choisi"], ["G", "Gestion : tout le camp sur un plan, information par information ; on peut y revoir un jour passé"]]],
	["Vue", [["Souris au bord de l'image, flèches ou ZQSD", "Déplacer"], ["Molette", "Approcher, éloigner"], ["Molette enfoncée", "Tirer la carte"], ["A et E", "Tourner"], ["Clic sur la petite carte", "Aller là (clic droit : y envoyer)"]]],
	["Temps", [["P", "Arrêter ou reprendre ; les ordres restent possibles"], ["F1, F2, F3", "Vitesse ×1, ×2, ×4"], ["F10", "Menu"]]],
]


class Pause extends Fenetre:
	func _init(actions: Array) -> void:
		super(620.0)
		titrer("Pause", "Âge I · Préhistoire")
		for a in actions:
			var b := Kit.bouton(a[0], a[1], 0.0, 70.0)
			if a[0] == "Reprendre":
				Kit.principal(b)
			corps.add_child(b)


class Aide extends Fenetre:
	func _init() -> void:
		super(1240.0, 760.0)
		titrer("Commandes", "Comme dans Age of Empires")
		for s in TOUCHES:
			corps.add_child(Kit.titre(22, s[0], Kit.LIMBE))
			for l in s[1]:
				var r := Kit.rangee(24)
				var a := Kit.texte(22, l[0], Kit.TEXTE, true)
				a.custom_minimum_size.x = 520.0
				var b := Kit.texte(22, l[1], Kit.DISCRET, true)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				r.add_child(a)
				r.add_child(b)
				corps.add_child(r)
		pied.add_child(Kit.vide_extensible())
		pied.add_child(Kit.principal(Kit.bouton("Fermer", fermer, 220.0, 66.0)))


## Écran d'accueil : un camp est déjà enregistré.
class Ouverture extends Fenetre:
	signal choisi(reprendre: bool)
	var _texte: Label

	func _init() -> void:
		super(860.0)
		titrer("Âge I : le camp")
		_texte = Kit.texte(23, "", Kit.DOUX, true)
		corps.add_child(_texte)
		for e in [["Nouveau camp", false], ["Reprendre", true]]:
			var b := Kit.bouton(e[0], func():
				fermer()
				choisi.emit(e[1]), 0.0, 76.0)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if e[1]:
				Kit.principal(b)
			pied.add_child(b)

	func proposer(d: Dictionary) -> void:
		_texte.text = "Un camp est enregistré, au jour %d. Un nouveau camp le remplacera." % int(d.get("jour", 1))
		ouvrir()
