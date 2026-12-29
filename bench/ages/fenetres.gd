extends RefCounted
## Fenêtres du camp : pause, commandes, ce qu'un nouvel âge a changé, et choix « reprendre ou
## recommencer » de l'accueil.

const Fenetre := preload("res://bench/ui/fenetre.gd")
const Kit := preload("res://bench/ui/kit.gd")
const Fichier := preload("res://bench/ages/sauvegarde.gd")

const PALISSADE := ["Palissade : appuyer, glisser, relâcher", "Tracer une ligne ; une porte s'ouvre au milieu si elle est assez longue"]
const CHARIOT := ["Clic droit sur la menuiserie", "Prendre un chariot, ou le rendre"]
const BATEAU := ["Clic droit sur des poissons, loin de la rive", "Y aller en bateau, s'il en reste un au camp de pêche"]
const PILLARD := ["Clic droit sur un pillard", "L'attaquer"]
const GARDE := ["Combattants : clic droit sur le sol", "Aller garder cet endroit ; ils attaquent d'eux-mêmes les pillards qui approchent"]
const RAMENER := ["Clic droit, le bâtiment qui forme les soldats choisi", "Là où ils iront"]
const CHATEAU := ["Clic droit sur le château fort", "S'y abriter ; clic gauche pour sonner l'alarme ou faire sortir tout le monde"]
const CANONS := ["Canons des pillards", "Ils bombardent le château de plus loin que ses tirs : clic droit sur un canonnier pour l'attaquer. En ruine, il se finit comme un chantier, sans repayer"]
const RESERVE := ["La réserve", "Avec les Fortifications et réserve, un habitant sur 20 prend un fusil quand un raid arrive, puis rentre chez lui ; choisir le fort pour la lever, la renvoyer ou l'empêcher de se lever seule"]
const ARMEE := ["L'armée", [["Formation, puis Ligne, Colonne ou Carré", "Ranger les combattants choisis (B, puis une lettre) ; elle compte à partir de 5, serrés"],
	["Clic droit sur le repaire des pillards", "L'assaillir : ouvrir une brèche, puis abattre la maison du chef. Les raids cessent alors"],
	["Clic droit sur une longueur de son enceinte", "Frapper là ; une machine de siège y frappe 5 fois plus fort. Contre la pierre, il faut une bombarde"], RAMENER, CHATEAU, CANONS, RESERVE]]
const ZONES := ["Les zones", [["V, ou Zones, puis clic gauche et glisser", "Tracer une zone le long d'une route ; elle se paie au tracé, puis ses bâtiments poussent seuls"],
	["Travailleurs choisis, clic droit dans une zone", "S'y installer, un par bâtiment vide : chacun vit de son métier et ne se dirige plus (Ctrl : y aller seulement)"],
	["Clic droit sur un bâtiment vide", "S'y installer : sans personne, il ne sert à rien"], ["Travailleurs sans ouvrage depuis une minute", "Ils s'installent d'eux-mêmes, s'il en reste plus de 8 à diriger"], ["Clic sur un habitant installé", "Voir sa famille, son métier, son humeur"], ["Clic sur le sol d'une zone", "Voir ses maisons, ce qui va encore y pousser et ses habitants"],
	["À l'Âge V, des récoltes trop maigres", "Le marché achète à votre réserve la nourriture qui manque aux habitants, 20 pièces les 100 ; choisir la Bourse pour dire combien il vous en laisse"],
	["À l'Âge V, des fermes de trop", "Une famille de paysans par jour déménage seule dans une fabrique vide ; avant la zone industrielle, dans une boutique"],
	["Une famille a faim", "Il faut un marché, et assez de fermes : chacune nourrit sa famille et 4 autres habitants"],
	["Zones, puis Coup de main", "10 habitants installés se dirigent de nouveau pendant 2 jours"], ["Clic sur le grenier ou le centre administratif", "Lancer la Grande moisson ou l'Appel aux familles"]]]
const COMMERCE := ["Le commerce", [["Zones, puis Zone commerciale", "Des boutiques y poussent ; tenues par quelqu'un, les habitants à moins de 60 m y achètent, et vous touchez votre part des ventes"],
	["Clic sur la Grande Halle, puis Commandes et foire", "Livrer à un marchand de passage ce qu'il cherche, à deux fois le prix ; ouvrir la foire"]]]
const INDUSTRIE := ["L'industrie", [["Zones, puis Zone industrielle", "Des fabriques y poussent : elles vous achètent du bois et du fer, et vous rendent votre part des biens qu'elles font"],
	["Clic sur la Manufacture royale", "Régler la réserve de bois et de fer que les fabriques vous laissent ; lancer la Grande commande"]]]
const CONTRATS := ["Les contrats de la Bourse", [["Clic sur la Bourse, puis Contrats", "Faire venir chaque jour de la nourriture, du bois, du fer ou du charbon, toujours au même prix ; un second clic rompt le contrat"]]]
const LOINTAIN := ["Banque et terres lointaines", [["Clic sur l'hôtel de ville, puis Explorateur", "Il part à cheval et revient avec une région et son port sur vos cartes"],
	["Clic sur le grand arsenal naval, puis un galion", "Il va et vient seul jusqu'à ce port, et rapporte trois fois plus qu'un navire"],
	["Clic sur la banque, puis Emprunter", "Trois jours de revenus tout de suite ; ils se rendent en six jours, un dixième en plus"]]]
const VAPEUR := ["Le charbon, les camions et les trains", [["Clic sur la préfecture, puis Machine à vapeur", "Les manufactures travaillent deux fois plus vite, tant qu'il reste du charbon ; la mine se bâtit sur un gisement"],
	["Bâtir, puis Gare", "La voie part de derrière elle jusqu'au bord de la carte : rien ne se bâtit dessus, mais les routes la coupent"],
	["Clic sur la gare, puis un train", "Il va et vient seul, avec 50 charbon par voyage, et ramène des voyageurs"], ["Clic sur l'usine mécanique, puis un camion", "Il va et vient seul par la route, avec 10 pétrole par voyage"],
	["Clic droit sur une mine ou un puits", "Y envoyer des travailleurs ; ceux qui habitent en ville y viennent aussi d'eux-mêmes"]]]
const BUREAUX := ["Les bureaux", [["Zones, puis Zone de bureaux", "Des bureaux y poussent, une fois le centre de transmissions en service ; tenus par un directeur, ils vendent des services, et vous touchez votre part"],
	["Clic sur le centre de transmissions, puis Grand projet", "La prochaine recherche, passage d'âge compris, prend deux fois moins de temps"]]]
const EQUIPES := ["Les équipes de la ville", [["Bâtir, puis Équipes de la ville", "Le commissariat, la caserne de pompiers et la décharge ont chacun leur équipe ; l'hôpital a ses ambulances. Elles font leur service seules"],
	["Équipes choisies, clic droit sur une urgence", "Pompiers sur un feu, police sur un voleur, ambulance sur un malade : elles y vont ; celles dont ce n'est pas le métier ne bougent pas"],
	["Équipes choisies, clic droit sur une rue", "Pompiers et ambulances attendent là ; la police y fait des rondes, qui éloignent les voleurs ; les éboueurs font la tournée du quartier"],
	["Équipes choisies, clic droit sur leur bâtiment, ou R", "Rentrer, et reprendre leur service"],
	["Ouvriers des travaux publics", "Les travailleurs que vous dirigez encore : sans ordre, ils vont d'eux-mêmes aux chantiers et à ce qui a brûlé"]]]
const DEBUT := ["Le premier jour", [["Personnes choisies, Bâtir, puis la grande tente", "La poser où l'on veut ; la charrette y va seule, et porte de quoi la bâtir"],
	["Clic droit sur la charrette", "La tirer, ou y rapporter ce que l'on porte"]]]
const TOUCHES := [
	DEBUT,
	["Choisir", [["Clic gauche", "Une personne"], ["Clic gauche et glisser", "Toutes celles du rectangle"], ["Double-clic, ou Ctrl + clic", "Toutes celles du même métier à l'écran"],
		["Maj + clic", "Ajouter ou retirer une personne"], ["Clic sur le sol, ou Échap", "Ne plus rien choisir"]]],
	["Donner un ordre", [["Clic droit sur le sol", "Aller là, en groupe"], ["Clic droit sur un arbre, un buisson, une pierre, des poissons", "Récolter, rapporter, recommencer"],
		["Clic droit sur un cerf", "Chasser, puis rapporter la viande"], ["Clic droit sur une chèvre", "La capturer si l'on sait le faire et qu'un enclos a de la place, sinon la chasser (Ctrl : la chasser)"], PILLARD, GARDE,
		["Clic droit sur la grande tente ou un dépôt, ou R", "Rapporter ce que l'on porte (R : au plus proche)"], ["Maj + clic droit", "Ajouter un ordre à la suite"], ["X", "S'arrêter"]]],
	["Bâtir et chercher", [["Bâtir, un bâtiment, puis clic gauche", "Le poser (Maj : en poser plusieurs à la suite)"], ["Clic droit ou Échap", "Renoncer à le poser"],
		["Clic droit sur un chantier", "Aider à le bâtir"], ["Clic droit sur des parcelles ou une ferme", "Y travailler"], ["Clic gauche sur un bâtiment", "Voir ses recherches et ses arrivées ; clic sur l'une d'elles : l'annuler"],
		["B, puis une lettre", "Prendre un bâtiment ou une recherche au clavier"], ["C, ou Route, puis clic gauche et glisser", "Tracer une route : un bâtiment ne sert que relié à la grande tente"], PALISSADE, CHARIOT, BATEAU, ["Clic droit, la grande tente choisie", "Là où iront les personnes qui arrivent"], ["Suppr", "Annuler le chantier ou démolir"], ["T", "Arbre de l'Âge I"]]],
	ARMEE,
	ZONES,
	COMMERCE,
	INDUSTRIE,
	CONTRATS,
	LOINTAIN,
	VAPEUR,
	BUREAUX,
	EQUIPES,
	["Groupes", [["Ctrl + chiffre", "Former le groupe"], ["Chiffre", "Rappeler le groupe (deux fois : aller le voir)"], ["Maj + chiffre", "Ajouter le groupe au choix"]]],
	["Trouver", [["Touche : (point-virgule sur un clavier anglais : .)", "Personne sans ouvrage suivante (Maj : toutes)"], ["H", "La grande tente"], ["Espace", "Aller voir ce qui est choisi"], ["G", "Gestion : tout le camp sur un plan, information par information ; on peut y revoir un jour passé"]]],
	["Vue", [["Souris au bord de l'image, flèches ou ZQSD", "Déplacer"], ["Molette", "Approcher, éloigner ; sur une planète, s'éloigner toujours plus y remonte"], ["Molette enfoncée", "Tirer la carte"], ["A et E", "Tourner"], ["Clic sur la petite carte", "Aller là (clic droit : y envoyer)"]]],
	["Temps", [["P", "Arrêter ou reprendre ; les ordres restent possibles"], ["F1, F2, F3", "Vitesse ×1, ×2, ×4"], ["F10", "Menu"]]],
]


## Les mêmes phrases, avec les mots de l'âge en cours.
static func dire_age(t: String) -> String:
	if Kit.age == 1:
		return t
	var maison := [["à la grande tente", "au centre administratif"], ["a grande tente choisie", "e centre administratif choisi"], ["a grande tente", "e centre administratif"], ["tout le camp", "toute la cité"]] if Kit.age >= 3 else []
	if Kit.age > 3:
		t = t.replace("e centre administratif", "e bâtiment administratif")
		for m in maison:
			m[1] = m[1].replace("centre", "bâtiment").replace("cité", "ville")
	for m in maison + [["des parcelles ou une ferme", "un champ, un élevage, une poterie ou un tissage"], ["a grande tente", "a maison communautaire"], ["rbre de l'Âge I", "rbre des évolutions"], ["tout le camp", "tout le village"], ["une ferme", "un enclos d'élevage"], ["des parcelles", "un champ"]]:
		t = t.replace(m[0], m[1])
	if Kit.age > 3:
		t = t.replace("une poterie ou un tissage", "un atelier ou une imprimerie")
	if Kit.age > 4:
		for m in [["Au bâtiment administratif", "À l'hôtel de ville"], ["au bâtiment administratif", "à l'hôtel de ville"], ["e bâtiment administratif", "'hôtel de ville"], ["Grande Halle", "Bourse"], ["le grenier", "la Ferme royale"], ["il faut une bombarde", "il faut une bombarde ou un canon mobile"], ["le château fort", "le château fort ou la forteresse"]]:
			t = t.replace(m[0], m[1])
	if Kit.age > 5:
		for m in [["l'hôtel de ville", "la préfecture"], ["L'hôtel de ville", "La préfecture"], ["de la Bourse", "du Grand magasin"], ["la Bourse", "le Grand magasin"], ["Bourse", "Grand magasin"], ["la Ferme royale", "la Halle aux grains"], ["À l'Âge V, des", "Des"], ["le château fort ou la forteresse", "le château fort ou le fort moderne"], ["bombardent le château de plus loin que ses tirs", "bombardent la forteresse de plus loin que ses tirs, mais un fort moderne les atteint"],
				["la Manufacture royale", "la Manufacture royale ou l'usine sidérurgique"], ["la réserve de bois et de fer que les fabriques vous laissent", "la réserve que les fabriques et les machines vous laissent"], ["du bois, du fer ou du charbon", "du charbon, du fer ou du pétrole"]]:
			t = t.replace(m[0], m[1])
	if Kit.age > 6:
		for m in [["La préfecture", "Le centre de contrôle"], ["de la préfecture", "du centre de contrôle"], ["à la préfecture", "au centre de contrôle"], ["la préfecture", "le centre de contrôle"], ["du Grand magasin", "du Palais des expositions"], ["Grand magasin", "Palais des expositions"], ["la Halle aux grains", "la Ferme mécanisée"]]:
			t = t.replace(m[0], m[1])
	return t


class Pause extends Fenetre:
	func _init(actions: Array) -> void:
		super(620.0)
		titrer("Pause", "Âge %s · %s" % [Kit.ROMAINS[Kit.age], Kit.NOMS[Kit.age]])
		for a in actions:
			var b := Kit.bouton(a[0], a[1], 0.0, 70.0)
			if a[0] == "Reprendre":
				Kit.principal(b)
			corps.add_child(b)


class Aide extends Fenetre:
	const Textes := preload("res://bench/ages/fenetres.gd")

	func _init() -> void:
		super(1240.0, 760.0)
		titrer("Commandes", "Comme dans Age of Empires")
		for s in TOUCHES:
			if s in [ARMEE, ZONES] and Kit.age < 3 or s == COMMERCE and Kit.age < 4 or s in [INDUSTRIE, CONTRATS, LOINTAIN] and Kit.age < 5 or s in [VAPEUR, BUREAUX, EQUIPES] and Kit.age < 6 or s == DEBUT and Kit.age > 1:
				continue
			corps.add_child(Kit.titre(22, Textes.dire_age(s[0]), Kit.LIMBE))
			for l in s[1]:
				if Kit.age == 1 and l in [PALISSADE, CHARIOT, BATEAU, PILLARD, GARDE] or Kit.age < 5 and l == CANONS or Kit.age < 6 and l == RESERVE:
					continue
				var r := Kit.rangee(24)
				var a := Kit.texte(22, Textes.dire_age(l[0]), Kit.TEXTE, true)
				a.custom_minimum_size.x = 520.0
				var b := Kit.texte(22, Textes.dire_age(l[1]), Kit.DISCRET, true)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				r.add_child(a)
				r.add_child(b)
				corps.add_child(r)
		pied.add_child(Kit.vide_extensible())
		pied.add_child(Kit.principal(Kit.bouton("Fermer", fermer, 220.0, 66.0)))


## Ce que le passage a changé : [icône, titre, phrase].
class NouvelAge extends Fenetre:
	func _init() -> void:
		super(1040.0)
		pied.add_child(Kit.vide_extensible())
		pied.add_child(Kit.principal(Kit.bouton("Continuer", fermer, 260.0, 66.0)))

	func annoncer(date: String, changements: Array) -> void:
		titrer("Âge %s · %s" % [Kit.ROMAINS[Kit.age], Kit.NOMS[Kit.age]], "Vers %s Des générations ont passé." % (date if date.ends_with(".") else date + "."))
		Kit.vider(corps)
		for c in changements:
			var r := Kit.rangee(18)
			var t := TextureRect.new()
			t.texture = fx.icon(c[0], 40, Kit.LIMBE)
			t.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			t.custom_minimum_size.x = 48.0
			r.add_child(t)
			var v := Kit.pile(2)
			v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var n := Kit.texte(23, c[1], Kit.TEXTE, true)
			n.add_theme_font_override("font", Kit.police("fort"))
			v.add_child(n)
			v.add_child(Kit.texte(21, c[2], Kit.DOUX, true))
			r.add_child(v)
			corps.add_child(r)
		ouvrir()
