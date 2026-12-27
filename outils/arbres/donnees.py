"""Arbre des douze âges : les données. Le document est produit par generer.py.

Bâtiment  : (nom, demande, rôle, fiche)
Évolution : (code, nom, où, demande, taille, lignée, gain, se complète avec, fiche)
demande : dans le même âge, « II.D3 » pour une évolution d'un âge passé, ou le nom d'un bâtiment plus ancien.
Règle de passage : (texte, ce qu'elle suppose acquis).
fiche : identifiant civ-1 ; "" = ajout proposé (★) ; "-" = document du propriétaire (Âge I)."""
M, N, T, C, S, K, E, G, H = "Matières", "Nourriture", "Transport", "Construction", "Savoir", "Combat", "Échanges", "Énergie", "Santé"

AGES = [
 dict(n="I", nom="Préhistoire", base="Grande tente communautaire", unite="50 nourriture + 50 bois", jours=3, pop="tous logés",
  depart="8 personnes, 4 hommes et 4 femmes. L'une tire une charrette qui porte de quoi bâtir la grande tente communautaire. Le joueur choisit l'endroit, elles la bâtissent, puis chassent, cueillent, ramassent du bois et de la pierre.",
  bats=[
   ("Grande tente communautaire", [], "Loge 8 personnes, reçoit les récoltes", "-"),
   ("Garde-manger communautaire", ["A2", "A3"], "Point de dépôt de nourriture à placer près des proies et des buissons", "-"),
   ("Réserve de matériaux", ["A3", "A4"], "Point de dépôt de bois et de pierre", "-"),
   ("Atelier de fabrication", ["A1", "A3"], "Recherches d'outils et d'armes", "-"),
   ("Abri familial rudimentaire", ["A3"], "Loge 4 personnes", "-"),
   ("Hutte en bois et végétaux", ["A3", "A4"], "Loge 8 personnes", "-"),
   ("Enclos rudimentaire", ["A3", "B1", "B2"], "Garde les animaux capturés vivants", "-"),
   ("Parcelles agricoles primitives", ["A3", "C1", "C2"], "Première nourriture cultivée", "-"),
   ("Ferme d'élevage primitive", ["A3", "B3", "Enclos rudimentaire"], "Nourriture régulière sans chasse", "-"),
   ("Prairie d'élevage", ["Ferme d'élevage primitive", "D2"], "Les animaux s'y nourrissent seuls", "-"),
   ("Grenier communautaire", ["A3", "C2"], "Point de dépôt des récoltes, double la réserve de grain", "-"),
   ("Camp de pêche", [], "Nourriture au bord de l'eau", "")],
  evos=[
   ("A1", "Outils rudimentaires", "Grande tente communautaire", [], "P", M, "Récolte + 50 % ; bois et pierre portés + 50 %", ["A2", "A4"], "-"),
   ("A2", "Conservation alimentaire", "Grande tente communautaire", [], "P", T, "Viande, poisson et fruits portés × 2", ["A1"], "-"),
   ("A3", "Outils de construction", "Grande tente communautaire", ["A1"], "M", C, "Bâtiments 25 % moins chers ; ouvre les constructions permanentes", ["A1"], "-"),
   ("A4", "Contenants", "Grande tente communautaire", [], "P", T, "Graines, bois et pierre portés × 2", ["A1", "A2"], "-"),
   ("B1", "Observation animale", "Grande tente communautaire", ["A3"], "P", N, "Animaux capturables marqués sur la carte, chances de capture + 50 %", ["B2"], "-"),
   ("B2", "Techniques de capture", "Grande tente communautaire", ["B1"], "M", N, "Ouvre les pièges, la capture vivante et l'enclos", ["B1"], "-"),
   ("B3", "Apprivoisement", "Enclos rudimentaire", [], "M", N, "Domestication 2 fois plus rapide ; ouvre la ferme d'élevage", ["B2"], "-"),
   ("C1", "Observation végétale", "Grande tente communautaire", ["A3"], "P", N, "Zones fertiles visibles sur la carte, cueillette + 25 %", ["A2"], "-"),
   ("C2", "Sélection des semences", "Grande tente communautaire", ["C1"], "M", N, "Récolte des parcelles + 25 % ; ouvre les parcelles et le grenier", ["A4"], "-"),
   ("C3", "Outils agricoles primitifs", "Parcelles agricoles primitives", [], "P", N, "Champs préparés 2 fois plus vite", ["C2"], "-"),
   ("D1", "Organisation des troupeaux", "Ferme d'élevage primitive", [], "M", N, "10 animaux par éleveur au lieu de 5", ["D3"], "-"),
   ("D2", "Installations et prairies", "Ferme d'élevage primitive", [], "M", N, "Moitié moins de nourriture à apporter aux animaux ; ouvre la prairie", ["D1"], "-"),
   ("D3", "Gestion de la reproduction", "Ferme d'élevage primitive", [], "M", N, "Naissances du troupeau 2 fois plus fréquentes", ["D1"], "-"),
   ("E1", "Entretien des cultures", "Parcelles agricoles primitives", ["C3"], "M", N, "Récolte des parcelles + 25 % de plus", ["C2"], "-"),
   ("E2", "Cycles agricoles", "Parcelles agricoles primitives", ["E1"], "M", N, "Attente entre deux récoltes divisée par 2", ["E1"], "-"),
   ("E3", "Outils agricoles perfectionnés", "Atelier de fabrication", ["E2"], "G", N, "1 personne par parcelle au lieu de 2", ["E2"], "-"),
   ("F1", "Armes de jet", "Atelier de fabrication", [], "P", K, "Portée de chasse et de combat × 2", ["B1"], ""),
   ("F2", "Arc", "Atelier de fabrication", ["F1"], "M", K, "Ouvre l'archer ; chasse + 50 %", ["A2"], ""),
   ("A5", "Transmission des savoirs", "Grande tente communautaire", ["A4"], "M", S, "Recherches 25 % plus rapides", ["A1"], "")],
  oblig=["Garde-manger communautaire", "Abri familial rudimentaire"],
  regles=[("Un garde-manger en service.", ["Garde-manger communautaire"]), ("Une habitation en service, abri ou hutte.", ["Abri familial rudimentaire"]),
   ("Assez de logements pour toute la population.", [])],
  choix=1, voies=[
   ("Agricole : parcelles en service et C3", ["Parcelles agricoles primitives", "C3"]),
   ("Pastorale : ferme d'élevage en service", ["Ferme d'élevage primitive"]),
   ("Mixte : les deux. L'agriculture et l'élevage de l'Âge II sont alors déjà acquis", ["Parcelles agricoles primitives", "C3", "Ferme d'élevage primitive"])]),

 dict(n="II", nom="Néolithique", base="Maison communautaire", unite="100 nourriture + 75 bois", jours=3, pop="300",
  depart="Le camp est devenu un village. La voie choisie à l'Âge I donne déjà A1 (agricole), A2 (pastorale) ou les deux (mixte).",
  bats=[
   ("Maison communautaire", [], "Bâtiment principal : le village se dirige d'ici", "MAISON_COMMUNAUTAIRE"),
   ("Maison en matériaux locaux", [], "Loge 10 personnes", "MAISON_MATERIAUX_LOCAUX"),
   ("Champ", ["A1"], "Produit 2 fois plus qu'une parcelle primitive", "CHAMP"),
   ("Enclos d'élevage", ["A2"], "Viande, lait et laine", "ENCLOS_ELEVAGE"),
   ("Grenier communautaire", ["A3"], "30 jours de nourriture en réserve", "GRENIER_COMMUNAUTAIRE"),
   ("Point d'eau aménagé", ["B1"], "Arrose les champs proches", "POINT_EAU_AMENAGE"),
   ("Espace de stockage protégé", ["B2"], "Point de dépôt pour toutes les ressources", "ESPACE_STOCKAGE_PROTEGE"),
   ("Atelier de poterie", ["A4"], "Poteries et recherches", "ATELIER_POTERIE"),
   ("Atelier de tissage", ["A2"], "Tissus et recherches", "ATELIER_TISSAGE"),
   ("Atelier de métallurgie primitive", ["C1"], "Le four de potier devient four à cuivre", "ATELIER_METALLURGIE_PRIMITIVE"),
   ("Atelier de menuiserie", [], "Bateaux, chariots, charpentes", "ATELIER_MENUISERIE"),
   ("Palissade", ["E1"], "Ferme le village aux raids", "PALISSADE")],
  evos=[
   ("A1", "Agriculture", "Maison communautaire", [], "M", N, "Ouvre le champ : 2 fois la récolte d'une parcelle", ["A3"], "AGRICULTURE"),
   ("A2", "Domestication animale", "Maison communautaire", [], "M", N, "Ouvre l'enclos et le tissage : viande et laine sans chasser", ["D3"], "DOMESTICATION_ANIMALE"),
   ("A3", "Techniques de stockage", "Maison communautaire", [], "P", N, "Réserve de nourriture × 3 ; ouvre le grenier si le village n'en a pas", ["A1"], "TECHNIQUES_STOCKAGE"),
   ("A4", "Brique crue", "Maison communautaire", [], "M", C, "15 habitants par maison au lieu de 10 ; ouvre la poterie", ["A3"], "BRIQUE_CRUE"),
   ("B1", "Irrigation", "Champ", [], "M", N, "Ouvre le point d'eau : récolte + 50 % pour les champs autour", ["A1"], "IRRIGATION"),
   ("B2", "Marques administratives", "Maison communautaire", ["A3"], "M", S, "Ouvre le stockage protégé : on dépose tout au même endroit, près du travail", ["C1"], "MARQUES_ADMINISTRATIVES"),
   ("C1", "Poterie", "Atelier de poterie", [], "P", T, "Grain et eau portés × 2", ["A1", "B2"], "POTERIE"),
   ("C2", "Tissage", "Atelier de tissage", [], "P", H, "Habitants + 40 % de points de vie ; ouvre l'échange de tissus", ["C1"], "TISSAGE"),
   ("C3", "Cuivre", "Atelier de métallurgie primitive", [], "G", M, "Bois et pierre récoltés + 50 %", ["C1", "D3"], "CUIVRE_METALLURGIE_PRIMITIVE"),
   ("D1", "Comptabilité", "Espace de stockage protégé", [], "G", S, "2 recherches en même temps au bâtiment principal, et dans toutes ses formes suivantes", ["B2"], "COMPTABILITE"),
   ("D2", "Menuiserie", "Atelier de menuiserie", [], "M", N, "Ouvre le bateau de pêche : 3 fois la pêche à pied", ["C1"], "MENUISERIE"),
   ("D3", "Animaux de trait", "Enclos d'élevage", [], "M", T, "Ouvre le chariot : 1 personne transporte pour 5", ["C3"], ""),
   ("E1", "Défense villageoise", "Maison communautaire", [], "P", K, "Ouvre le défenseur, le frondeur et la palissade", ["C2"], ""),
   ("E2", "Pointes de cuivre", "Atelier de métallurgie primitive", ["C3"], "M", K, "Dégâts des combattants + 50 %", ["E1"], "")],
  oblig=["A1", "A2", "A3", "Grenier communautaire", "Champ"],
  regles=[("Agriculture, domestication et stockage connus.", ["A1", "A2", "A3"]), ("Maison communautaire, grenier et trois champs.", ["Maison communautaire", "Grenier communautaire", "Champ"]),
   ("30 jours de nourriture, sans famine.", ["Grenier communautaire"])],
  choix=2, voies=[("Irrigation et point d'eau", ["Point d'eau aménagé"]), ("Cuivre", ["C3"]),
   ("Marques administratives et stockage protégé", ["Espace de stockage protégé"]), ("Poterie et tissage, échangés avec un autre village ou des nomades de passage ★", ["C1", "C2"])]),

 dict(n="III", nom="Antiquité", base="Centre administratif", unite="150 nourriture + 100 pierre", jours=5, pop="1 000",
  depart="Le village est devenu une cité. Elle a des métiers, des chefs et des voisins.",
  bats=[
   ("Centre administratif", [], "Bâtiment principal", "CENTRE_ADMINISTRATIF"),
   ("Grenier", [], "Le grenier communautaire, agrandi", "GRENIER"),
   ("Forge", [], "Fait le fer, les outils et les armes", "FORGE"),
   ("Rempart", ["A2"], "Mur de pierre autour de la cité", "REMPART"),
   ("Marché", ["A4"], "Nourrit la ville, verse la part du joueur, achète et vend", "MARCHE"),
   ("Bâtiment civique", ["B1"], "Lois, impôts, diplomatie", "BATIMENT_CIVIQUE"),
   ("Village", ["C1"], "Centre d'une zone agricole éloignée : dépôt et réserves", "VILLAGE"),
   ("Temple", ["A2"], "Rassemble la population", "TEMPLE"),
   ("Aqueduc", ["D2"], "Amène l'eau de loin", "AQUEDUC"),
   ("Camp militaire", [], "Forme les soldats", "CAMP_MILITAIRE")],
  evos=[
   ("A1", "Administration territoriale", "Centre administratif", [], "M", S, "Territoire où bâtir × 2", ["C1"], "ADMINISTRATION_TERRITORIALE"),
   ("A2", "Architecture en pierre", "Centre administratif", [], "M", C, "Bâtiments × 2 en points de vie ; ouvre le rempart, le temple et la zone résidentielle", ["D2"], "ARCHITECTURE_PIERRE"),
   ("A3", "Travail du fer", "Forge", [], "M", M, "Bois, pierre et métaux récoltés + 50 %", ["D4"], ""),
   ("A4", "Monnaie", "Centre administratif", [], "P", E, "Ouvre le marché : toute ressource peut s'acheter ou se vendre", ["B2", "B3"], "MONNAIE"),
   ("B1", "Écriture", "Centre administratif", [], "M", S, "Ouvre le bâtiment civique ; recherches 25 % plus rapides", ["B2"], "ECRITURE"),
   ("B2", "Lois et fiscalité", "Bâtiment civique", ["A4"], "M", E, "Ouvre l'impôt : 1 pièce par habitant et par jour, sans travailleur", ["A4"], "FISCALITE"),
   ("B3", "Routes commerciales", "Marché", [], "M", E, "Ouvre la caravane : plus la cité visitée est loin, plus elle rapporte", ["D1"], "ROUTES_COMMERCIALES"),
   ("C1", "Réseaux de production", "Centre administratif", ["A1"], "M", T, "Ouvre le village : trajets 2 fois plus courts pour les champs et les forêts éloignés", ["A1", "C2"], "RESEAUX_PRODUCTION"),
   ("C2", "Domaines autonomes", "Village", [], "M", N, "Chaque village nourrit seul 100 habitants", ["C1"], ""),
   ("C3", "Cultes communs", "Temple", [], "M", S, "Production + 25 % autour du temple", ["A2"], ""),
   ("D1", "Ingénierie civile", "Centre administratif", ["A2"], "M", T, "Pave les routes et ouvre les ponts : déplacements + 50 % sur la route", ["B3"], "INGENIERIE_CIVILE"),
   ("D2", "Conduites d'eau", "Centre administratif", ["A2"], "G", C, "Ouvre l'aqueduc : habitants par logement + 50 %", ["A2"], ""),
   ("D3", "Diplomatie", "Bâtiment civique", [], "M", E, "Ouvre l'alliance : un voisin envoie des renforts et commerce sans taxe", ["B3"], "DIPLOMATIE"),
   ("D4", "Araire", "Forge", ["A3", "II.D3"], "M", N, "Le bœuf tire l'outil : 4 paysans font le travail de 5", ["A3"], ""),
   ("E1", "Infanterie organisée", "Camp militaire", [], "M", K, "Ouvre l'infanterie légère, l'infanterie lourde et les formations", ["A3"], ""),
   ("E2", "Machines de siège", "Camp militaire", ["E1"], "G", K, "Ouvre la machine de siège : 5 fois plus de dégâts aux murs", ["E1"], "MACHINES_SIEGE_ANTIQUES")],
  oblig=["A1", "A2", "A4", "Forge", "Grenier", "Rempart", "Marché"],
  regles=[("Administration territoriale, architecture en pierre et monnaie connues.", ["A1", "A2", "A4"]), ("Forge, grenier, rempart et marché.", ["Forge", "Grenier", "Rempart", "Marché"]),
   ("Une crise ★ (mauvaise récolte, commerce coupé ou pillards) traversée sans perdre le centre administratif. Elle commence quand le joueur lance la recherche de passage : il choisit donc son moment.", [])],
  choix=2, voies=[("Trois villages qui se nourrissent seuls", ["C2"]), ("Lois et fiscalité", ["B2"]),
   ("Un temple et des cultes communs", ["C3"]), ("Une caravane qui circule pendant la crise", ["B3"])]),

 dict(n="IV", nom="Moyen Âge", base="Bâtiment administratif", unite="150 bois + 100 pièces", jours=4, pop="2 000",
  depart="Les grandes routes de l'Antiquité sont coupées. Les villes font revivre le commerce avec leurs halles et leurs foires.",
  bats=[
   ("Bâtiment administratif", [], "Bâtiment principal", "BATIMENT_ADMINISTRATIF"),
   ("Marché", [], "Hérité de l'Âge III, il se transforme en Grande Halle", "MARCHE"),
   ("Forge", [], "Fait le fer, les outils et les armes", "FORGE"),
   ("Domaine seigneurial", [], "Recherches agricoles ; dirige la zone agricole qui l'entoure", "DOMAINE_SEIGNEURIAL"),
   ("Atelier", ["A1"], "Transforme les matières en biens à vendre", "ATELIER"),
   ("Grande Halle", ["Marché", "A2"], "Monument du commerce, un seul par ville : foires, commandes et zone commerciale", "HALLE"),
   ("Moulin", ["B2"], "Eau ou vent à la place des bras ; monument de la zone agricole", "MOULIN"),
   ("Atelier d'imprimerie", ["B3"], "Produit des livres", ""),
   ("Chantier naval", ["A4"], "Navires de mer et de fleuve", "CHANTIER_NAVAL"),
   ("Arsenal", ["A3"], "Armes, poudre et canons", "ARSENAL"),
   ("Université", ["A4"], "Recherches du savoir", ""),
   ("Château fort", ["A3", "A4"], "Tient une région et abrite ses habitants", "CHATEAU_FORT")],
  evos=[
   ("A1", "Artisanat urbain", "Bâtiment administratif", [], "M", M, "Ouvre l'atelier : une ressource transformée se vend 3 fois plus cher", ["A2"], "ARTISANAT_URBAIN"),
   ("A2", "Réseaux marchands", "Marché", [], "M", E, "Ouvre la Grande Halle et la zone commerciale ; profit de chaque vente + 50 %", ["A1"], "RESEAUX_MARCHANDS"),
   ("A3", "Métallurgie", "Forge", [], "M", M, "Fer produit + 50 % ; ouvre l'arsenal", ["E2"], "METALLURGIE"),
   ("A4", "Techniques de construction", "Bâtiment administratif", [], "M", C, "Maisons à étages : 2 fois plus d'habitants sur la même place", ["B1"], "TECHNIQUES_CONSTRUCTION"),
   ("B1", "Charrue lourde", "Domaine seigneurial", [], "M", N, "Ouvre les terres lourdes, jusque-là incultes : récolte + 25 %", ["B2", "D1"], "AMELIORATION_OUTILS_AGRICOLES"),
   ("B2", "Moulins", "Domaine seigneurial", [], "M", N, "Ouvre le moulin : moudre ne prend plus de bras, 4 paysans nourrissent autant que 5", ["B1"], "MOULINS"),
   ("B3", "Imprimerie", "Université", ["A3"], "M", S, "Ouvre l'atelier d'imprimerie : des livres à vendre ; recherches 25 % plus rapides", ["A1"], ""),
   ("C1", "Navigation maritime et fluviale", "Chantier naval", [], "M", E, "Ouvre le navire marchand : 5 fois la charge d'une caravane", ["A2"], "NAVIGATION_MARITIME_FLUVIALE"),
   ("C2", "Poudre et artillerie", "Arsenal", [], "G", K, "Ouvre la bombarde : portée × 2 et murs de pierre percés", ["A3"], "ARTILLERIE_POUDRE"),
   ("D1", "Collier d'épaule", "Domaine seigneurial", ["II.D3"], "P", T, "Charge des chariots × 2", ["B1"], ""),
   ("E1", "Arbalète", "Château fort", [], "M", K, "Ouvre l'arbalétrier : 2 fois plus de dégâts aux soldats en armure", ["E2"], "ARBALETE"),
   ("E2", "Protections défensives", "Forge", ["A3"], "M", K, "Soldats + 50 % de points de vie ; ouvre le chevalier", ["A3"], "PROTECTIONS_DEFENSIVES")],
  oblig=["A1", "A2", "A3", "Grande Halle"],
  regles=[("Artisanat urbain, réseaux marchands et métallurgie connus.", ["A1", "A2", "A3"]), ("Grande Halle et bâtiment administratif.", ["Grande Halle", "Bâtiment administratif"]),
   ("Commerce bénéficiaire.", ["Grande Halle"])],
  choix=2, voies=[("Imprimerie", ["Atelier d'imprimerie"]), ("Navigation et chantier naval", ["C1"]),
   ("Poudre et artillerie", ["C2"]), ("Un moulin en service", ["Moulin"])]),

 dict(n="V", nom="Renaissance", base="Hôtel de ville", unite="300 pièces + 150 fer", jours=4, pop="3 500",
  depart="Les villes sont riches, les livres circulent, les navires partent au loin.",
  bats=[
   ("Hôtel de ville", [], "Bâtiment principal", ""),
   ("Fonderie royale", ["A1"], "Produit le fer en grand", "FONDERIE_ROYALE"),
   ("Manufacture royale", ["A2", "A3"], "Production en grand", "MANUFACTURE_ROYALE"),
   ("Manufacture de tissus", ["A3"], "Tissus à vendre", ""),
   ("Grand arsenal naval", [], "Grands navires", "GRAND_ARSENAL_NAVAL"),
   ("Intendance", ["C1"], "Impôts et chantiers", ""),
   ("Banque", [], "Prêts et trésor", ""),
   ("Manufacture d'armes", ["A3"], "Armes à feu", "MANUFACTURE_ARMES"),
   ("Fonderie d'artillerie", ["Fonderie royale"], "Canons et mortiers", "FONDERIE_ARTILLERIE"),
   ("Forteresse bastionnée", ["E3"], "Résiste au canon", "FORTERESSE_BASTIONNEE")],
  evos=[
   ("A1", "Sciences", "Hôtel de ville", [], "M", S, "Gisements de charbon marqués sur la carte ; ouvre la fonderie : production de fer × 2", ["A3"], "SCIENCES"),
   ("A2", "Mécanismes", "Hôtel de ville", [], "M", M, "Production des ateliers + 50 %", ["A3"], "MECANISMES"),
   ("A3", "Production manufacturière", "Hôtel de ville", [], "G", M, "Ouvre la manufacture et la zone industrielle : 10 ouvriers produisent comme 20 artisans", ["A2"], "PRODUCTION_MANUFACTURIERE"),
   ("A4", "Rotation des cultures", "Hôtel de ville", [], "M", N, "Plus de jachère : récolte + 25 % sur la même terre, des paysans peuvent changer de métier", ["A3"], ""),
   ("B1", "Cartographie", "Hôtel de ville", [], "M", E, "Ouvre l'explorateur : il révèle des régions entières et leurs ports", ["B2"], "CARTOGRAPHIE"),
   ("B2", "Construction navale", "Grand arsenal naval", ["B1", "IV.C1"], "G", T, "Ouvre le galion : charge × 3 et commerce lointain", ["B1", "D1"], "CONSTRUCTION_NAVALE"),
   ("B3", "Métiers à tisser améliorés", "Manufacture de tissus", [], "M", E, "Production de tissus × 2", ["B2"], ""),
   ("C1", "Administration", "Hôtel de ville", [], "M", S, "2 chantiers de plus en même temps ; ouvre l'intendance", ["C2"], "ADMINISTRATION"),
   ("C2", "Fiscalité", "Intendance", ["III.B2"], "M", E, "Impôts + 50 %", ["C3"], "FISCALITE"),
   ("C3", "Banque et crédit", "Banque", [], "M", E, "Ouvre l'emprunt : 3 mois de revenus disponibles tout de suite", ["C2"], ""),
   ("D1", "Navigation", "Grand arsenal naval", ["IV.C1"], "P", T, "Navires 50 % plus rapides", ["B2"], "NAVIGATION"),
   ("D2", "Immeubles de brique", "Hôtel de ville", [], "M", C, "Habitants par maison + 50 %, l'incendie ne passe plus d'une maison à l'autre", ["A3"], ""),
   ("E1", "Armes à feu", "Manufacture d'armes", ["IV.C2"], "M", K, "Ouvre le mousquetaire : 2 fois les dégâts d'un arbalétrier", ["E2"], "ARMES_FEU"),
   ("E2", "Artillerie", "Fonderie d'artillerie", ["IV.C2"], "M", K, "Ouvre le canon mobile, 2 fois plus rapide à déplacer que la bombarde", ["E1"], "ARTILLERIE"),
   ("E3", "Fortification bastionnée", "Hôtel de ville", ["E2"], "G", K, "Ouvre la forteresse : 3 fois plus résistante au canon qu'un château", ["E2"], "")],
  oblig=["A1", "A2", "A3", "Manufacture royale", "Fonderie royale"],
  regles=[("Sciences, mécanismes et production manufacturière connus.", ["A1", "A2", "A3"]), ("Manufacture royale, fer produit et charbon assuré : un gisement trouvé, ou un contrat signé à la Bourse.", ["Manufacture royale", "Fonderie royale", "A1"]),
   ("Moins de la moitié des travailleurs aux champs ★ (A4 aide beaucoup).", [])],
  choix=2, voies=[("Trésor de 12 mois de dépenses ★", ["Banque"]), ("Cartographie, galion et commerce lointain", ["B2"]),
   ("Administration et fiscalité", ["C2"]), ("Production régulière de tissus", ["B3"])]),

 dict(n="VI", nom="Révolution industrielle", base="Préfecture", unite="500 pièces + 250 fer", jours=5, pop="8 000",
  depart="Le charbon est là, les manufactures aussi. Il manque la force pour les faire tourner.",
  bats=[
   ("Préfecture", [], "Bâtiment principal", ""),
   ("Mine de charbon", ["A1"], "Alimente les machines ; se bâtit sur un gisement, ou devient un dépôt livré par contrat", "MINE_CHARBON"),
   ("Centrale électrique", ["A1", "Mine de charbon"], "Éclaire la ville et fait tourner les usines", ""),
   ("Usine sidérurgique", ["A1", "Mine de charbon"], "Un haut fourneau qui fait la fonte, puis l'acier avec A2", "USINE_SIDERURGIQUE"),
   ("Usine mécanique", ["A1"], "Machines et recherches", "USINE_MECANIQUE"),
   ("Puits de pétrole", ["A5"], "Carburant ; se bâtit sur un gisement, ou devient un dépôt livré par contrat", ""),
   ("Gare", ["A1", "A2"], "Trains de marchandises et de voyageurs", "GARE"),
   ("Centre de transmissions", [], "Télégraphe et téléphone", "CENTRE_TRANSMISSIONS"),
   ("Hôpital", [], "Soigne la population et les blessés", "HOPITAL"),
   ("École publique", [], "Forme les travailleurs", ""),
   ("Commissariat", [], "Départ de la police : arrête les voleurs, patrouille", ""),
   ("Caserne de pompiers", [], "Départ des pompiers : éteint les incendies", ""),
   ("Décharge", [], "Départ des éboueurs : reçoit les ordures de la ville", ""),
   ("Fort moderne", ["A2"], "Défend la région", "FORT_MODERNE"),
   ("Manufacture d'armes", ["A2"], "Fusils et canons", "MANUFACTURE_ARMES")],
  evos=[
   ("A1", "Machine à vapeur", "Préfecture", [], "G", G, "Production des mines et manufactures × 2 ; ouvre la mine de charbon", ["A2", "B1"], "VAPEUR"),
   ("A2", "Sidérurgie", "Usine sidérurgique", [], "M", M, "Ouvre l'acier : bâtiments et machines + 50 % de points de vie", ["B1"], "SIDERURGIE"),
   ("A3", "Machines-outils", "Usine mécanique", [], "M", M, "Production des usines + 50 %", ["A4"], "MACHINES_OUTILS"),
   ("A4", "Standardisation", "Usine mécanique", ["A3"], "M", M, "Usines, trains et armes 30 % moins chers", ["A3"], "STANDARDISATION"),
   ("A5", "Moteur thermique", "Usine mécanique", ["A3"], "G", T, "Ouvre le camion : 4 fois la charge d'un chariot, sans rails ; ouvre le puits", ["B1"], "MOTEUR_THERMIQUE"),
   ("B1", "Rails et locomotives", "Gare", [], "M", T, "Ouvre le train : 1 train transporte comme 20 chariots", ["A2"], "LOCOMOTIVES"),
   ("B2", "Télégraphe", "Centre de transmissions", [], "M", E, "Ouvre la zone de bureaux ; prix de toutes les villes visibles, ventes + 25 %", ["B1"], "TELEGRAPHE"),
   ("C1", "Antisepsie", "Hôpital", [], "M", H, "Malades et blessés guéris 2 fois plus vite", ["C2"], "ANTISEPSIE"),
   ("C2", "Fortifications et réserve", "Fort moderne", [], "M", K, "Ouvre la mobilisation : 1 habitant sur 20 prend les armes en cas d'alerte", ["E1"], "FORTIFICATIONS"),
   ("D1", "Engrais", "Usine mécanique", [], "M", N, "Récolte + 25 %, même sur les terres pauvres", ["A5"], ""),
   ("D2", "Enseignement public", "École publique", [], "M", S, "Production des travailleurs formés + 25 %", ["A3"], ""),
   ("D3", "Logement ouvrier", "Préfecture", [], "M", C, "Ouvre la densité moyenne, avec les quartiers ouvriers : habitants par lot × 2", ["A2"], ""),
   ("E1", "Armes à répétition", "Manufacture d'armes", ["V.E1"], "M", K, "Cadence de tir × 2", ["C2"], "ARMES_REPETITION"),
   ("E2", "Artillerie rayée", "Manufacture d'armes", ["V.E2"], "M", K, "Portée des canons + 50 %", ["E1"], "ARTILLERIE_RAYEE")],
  oblig=["A3", "A4", "A5", "Usine sidérurgique", "Usine mécanique", "Gare", "Puits de pétrole", "Centrale électrique"],
  regles=[("Moteur thermique, machines-outils et standardisation connus.", ["A5", "A3", "A4"]), ("Usine sidérurgique, usine mécanique, gare et centrale électrique.", ["Usine sidérurgique", "Usine mécanique", "Gare", "Centrale électrique"]),
   ("Acier et pétrole livrés sans rupture.", ["A2", "Puits de pétrole"])],
  choix=2, voies=[("Télégraphe", ["B2"]), ("Antisepsie et hôpital", ["C1"]),
   ("Deux villes reliées par le train", ["B1"]), ("Fort moderne et armée de réserve", ["C2"])]),

 dict(n="VII", nom="Ère moderne", base="Centre de contrôle", unite="800 billets + 400 acier", jours=5, pop="12 000",
  depart="Moteurs, acier et pétrole ont changé la ville. Il faut maintenant tout coordonner à distance.",
  bats=[
   ("Centre de contrôle", [], "Bâtiment principal", "CENTRE_CONTROLE"),
   ("Poste radar", ["A1"], "Voit venir les avions et les tempêtes", "POSTE_RADAR"),
   ("Centre logistique", [], "Gère les stocks", "CENTRE_LOGISTIQUE"),
   ("Dépôt de carburant", [], "Ravitaille les véhicules", "DEPOT_CARBURANT"),
   ("Usine de moteurs", ["A4"], "Moteurs de camions, de chars et d'avions", "USINE_MOTEURS"),
   ("Hôpital", [], "Hérité de l'Âge VI", "HOPITAL"),
   ("Institut de recherche nucléaire", ["A1"], "Recherche sur l'atome", ""),
   ("Usine d'avions", ["B1"], "Avions civils et militaires", "USINE_AVIONS"),
   ("Base aérienne", ["A4"], "Accueille les avions", "BASE_AERIENNE"),
   ("Centre radio", ["A1"], "Informe et coordonne", "CENTRE_RADIO"),
   ("Usine de chars", ["Usine de moteurs"], "Blindés", "USINE_CHARS"),
   ("Port militaire", [], "Navires et sous-marins", "PORT_MILITAIRE")],
  evos=[
   ("A1", "Radio", "Centre de contrôle", [], "M", S, "Champ de vision de toutes les unités + 50 %", ["A2", "C1"], "RADIO"),
   ("A2", "Radar", "Poste radar", [], "M", K, "Attaques et tempêtes vues 1 jour à l'avance", ["B2"], "RADAR"),
   ("A3", "Logistique à grande échelle", "Centre logistique", [], "M", T, "Ouvre le stock commun : tous les entrepôts partagent leurs ressources, 0 trajet entre eux", ["A4"], "LOGISTIQUE_GRANDE_ECHELLE"),
   ("A4", "Carburants", "Dépôt de carburant", [], "P", T, "Véhicules 50 % plus rapides", ["D1"], "CARBURANTS"),
   ("A5", "Physique nucléaire", "Institut de recherche nucléaire", [], "G", S, "Gisements d'uranium marqués sur la carte ; ouvre le programme nucléaire", ["A1"], ""),
   ("B1", "Production standardisée", "Usine de moteurs", [], "M", M, "Production de toutes les usines + 50 %", ["A3"], "PRODUCTION_STANDARDISEE"),
   ("B2", "Aviation", "Base aérienne", ["Usine d'avions"], "G", K, "Ouvre le chasseur et l'avion de transport, qui passent au-dessus de tout", ["A2"], "AVIATION_TACTIQUE"),
   ("C1", "Transmissions", "Centre radio", [], "M", S, "Renforts, secours et pompiers 2 fois plus rapides", ["A1"], "TRANSMISSIONS"),
   ("D1", "Tracteur", "Usine de moteurs", [], "M", N, "1 agriculteur fait le travail de 3", ["A4"], ""),
   ("D2", "Béton armé", "Centre de contrôle", [], "M", C, "Ouvre la haute densité : immeubles de 8 étages, habitants par lot × 2", ["B1"], ""),
   ("D3", "Antibiotiques", "Hôpital", [], "M", H, "Ouvre l'opération : les blessés graves sont sauvés et reprennent le travail", ["C1"], ""),
   ("E1", "Blindage et chenilles", "Usine de chars", [], "G", K, "Ouvre le char : il traverse les tranchées et protège l'infanterie", ["B1"], "BLINDAGE"),
   ("E2", "Sous-marins", "Port militaire", [], "M", K, "Ouvre le sous-marin, invisible sans radar", ["A2"], "SOUS_MARINS")],
  oblig=["A1", "A2", "A3", "A5", "Poste radar", "Usine de moteurs", "Hôpital"],
  regles=[("Radio, radar et logistique à grande échelle connus.", ["A1", "A2", "A3"]), ("Poste radar, usine de moteurs et hôpital.", ["Poste radar", "Usine de moteurs", "Hôpital"]),
   ("Programme de recherche nucléaire ★ et uranium assuré, par un gisement ou par un contrat. Aucune arme n'est demandée.", ["A5"])],
  choix=2, voies=[("Production standardisée et usine d'avions", ["Usine d'avions"]), ("Transmissions et centre radio", ["C1"]),
   ("Antibiotiques à l'hôpital ★", ["D3"]), ("Un port militaire et ses sous-marins", ["E2"])]),

 dict(n="VIII", nom="Ère atomique", base="Centre de gouvernement", unite="1 200 billets + 500 acier", jours=5, pop="16 000",
  depart="L'atome est compris, l'électronique arrive. Deux courses commencent : l'énergie nucléaire et l'espace.",
  bats=[
   ("Centre de gouvernement", [], "Bâtiment principal", ""),
   ("Centre de recherche informatique", [], "Électronique et calcul", ""),
   ("Centrale électrique", [], "Passe du charbon au pétrole et au gaz", ""),
   ("Centrale nucléaire civile", ["B1"], "Remplace 5 centrales classiques", "CENTRALE_NUCLEAIRE_CIVILE"),
   ("Usine de semi-conducteurs", ["A2"], "Produit le silicium ; demande des terres rares, par gisement ou par contrat", ""),
   ("Base de lancement", ["C1"], "Fusées et satellites", ""),
   ("Coopérative agricole", [], "Recherches agricoles", ""),
   ("Centre radar", [], "Surveille tout le territoire", "CENTRE_RADAR"),
   ("Base aérienne", [], "Avions à réaction et missiles", "BASE_AERIENNE")],
  evos=[
   ("A1", "Transistors", "Centre de recherche informatique", [], "M", E, "Ouvre les appareils électroniques : un bien qui se vend 3 fois plus cher que les autres", ["A2"], "TRANSISTORS"),
   ("A2", "Circuits intégrés", "Centre de recherche informatique", ["A1"], "M", M, "Ouvre l'usine de semi-conducteurs ; appareils électroniques 50 % moins chers à produire", ["B3"], "CIRCUITS_INTEGRES"),
   ("A3", "Microprocesseurs", "Centre de recherche informatique", ["A2"], "G", E, "Ouvre les bureaux informatisés : revenus des bureaux + 50 %", ["C3"], "MICROPROCESSEURS"),
   ("A4", "Réseau électrique interconnecté", "Centrale électrique", [], "M", G, "Les centrales s'entraident : une panne ne coupe plus aucun quartier, électricité + 25 %", ["B1"], ""),
   ("B1", "Fission contrôlée", "Centre de gouvernement", ["VII.A5"], "G", G, "Ouvre la centrale nucléaire : 1 en remplace 5", ["A4"], ""),
   ("B2", "Sûreté nucléaire", "Centrale nucléaire civile", [], "M", G, "Réacteurs à pleine puissance : électricité nucléaire + 50 %", ["B1"], ""),
   ("B3", "Affinage du silicium", "Usine de semi-conducteurs", [], "M", M, "Production de silicium × 2", ["A2"], ""),
   ("C1", "Fusées", "Centre de gouvernement", [], "G", S, "Ouvre la base de lancement", ["C2"], ""),
   ("C2", "Satellites", "Base de lancement", ["A1"], "G", S, "Carte entière visible, météo connue 5 jours à l'avance", ["D1"], ""),
   ("C3", "Réseaux expérimentaux", "Centre de recherche informatique", ["A3"], "M", S, "2 centres reliés travaillent ensemble : recherches 33 % plus rapides", ["A3"], "RESEAUX_EXPERIMENTAUX"),
   ("D1", "Semences modernes", "Coopérative agricole", [], "M", N, "Récolte × 2 : moitié moins de champs pour la même ville", ["C2"], ""),
   ("D2", "Avion à réaction", "Base aérienne", ["VII.B2"], "M", T, "Transport aérien 2 fois plus rapide ; ouvre les vols de voyageurs", ["E1"], ""),
   ("D3", "Préfabrication", "Centre de gouvernement", [], "M", C, "Immeubles construits 2 fois plus vite, 50 % d'habitants en plus par lot", ["A4"], ""),
   ("E1", "Missiles guidés", "Base aérienne", ["A1", "VII.B2"], "G", K, "Portée des avions et des défenses × 3", ["E2"], ""),
   ("E2", "Systèmes embarqués", "Centre radar", ["A2"], "M", K, "Précision des unités motorisées + 50 %", ["E1"], "SYSTEMES_EMBARQUES_LIMITES")],
  oblig=["A1", "A2", "A3", "Centre de recherche informatique", "Usine de semi-conducteurs", "Centrale électrique"],
  regles=[("Transistors, circuits intégrés et microprocesseurs connus.", ["A1", "A2", "A3"]), ("Centre de recherche informatique ★ et usine de semi-conducteurs.", ["Centre de recherche informatique", "Usine de semi-conducteurs"]),
   ("Aucune coupure d'électricité pendant la recherche de passage (A4 aide beaucoup).", ["Centrale électrique"])],
  choix=2, voies=[("Réseaux expérimentaux", ["C3"]), ("Un satellite en orbite ★", ["C2"]),
   ("Une centrale nucléaire civile sans incident", ["Centrale nucléaire civile"]), ("Silicium et terres rares livrés régulièrement, par gisement ou par contrat", ["B3"])]),

 dict(n="IX", nom="Ère numérique", base="Centre de gestion urbaine", unite="2 000 billets + 800 silicium", jours=6, pop="20 000",
  depart="Tout est relié. La ville produit des données autant que des objets.",
  bats=[
   ("Centre de gestion urbaine", [], "Bâtiment principal", "CENTRE_GESTION_URBAINE"),
   ("Centre de calcul IA", [], "Entraîne les intelligences artificielles", "CENTRE_CALCUL_IA"),
   ("Centre de données", [], "Héberge les services en ligne", "CENTRE_DONNEES"),
   ("Centre de robotique", ["A1"], "Conçoit les robots", "CENTRE_ROBOTIQUE"),
   ("Usine robotisée", ["A2"], "Produit jour et nuit", "USINE_ROBOTISEE"),
   ("Centre de lancement", [], "Lanceurs lourds", ""),
   ("Laboratoire de cybersécurité", [], "Protège les réseaux", "LABORATOIRE_CYBERSECURITE"),
   ("Usine de batteries", [], "Batteries ; demande lithium, cobalt et nickel, par gisement ou par contrat", ""),
   ("Agence spatiale commune", ["C2"], "Programme partagé avec un allié", ""),
   ("Centre de cyberdéfense", [], "Opérations militaires", "CENTRE_CYBERDEFENSE")],
  evos=[
   ("A1", "IA industrielle", "Centre de calcul IA", [], "G", M, "Chaque usine tourne avec 2 fois moins de personnel", ["A2"], "IA_INDUSTRIELLE"),
   ("A2", "IA embarquée", "Centre de robotique", [], "G", M, "Ouvre les robots et l'usine robotisée, qui tourne la nuit : production × 2", ["A1"], "IA_EMBARQUEE"),
   ("A3", "Lanceur réutilisable", "Centre de lancement", ["VIII.C1"], "G", T, "Un lancement coûte 5 fois moins cher", ["B2"], ""),
   ("A4", "Informatique en nuage", "Centre de données", [], "M", S, "Chaque administration sert 2 fois plus d'habitants", ["B1"], ""),
   ("B1", "Cryptographie et segmentation", "Laboratoire de cybersécurité", [], "M", E, "Ouvre les paiements en ligne : ventes + 50 % ; une cyberattaque se répare en 1 jour au lieu de 5", ["A4"], "CRYPTOGRAPHIE"),
   ("B2", "Positionnement par satellites", "Centre de gestion urbaine", ["VIII.C2"], "M", T, "Livraisons et secours 25 % plus rapides, partout sur la carte", ["D2"], "GALILEO"),
   ("C1", "Batteries", "Usine de batteries", [], "M", G, "Ouvre les toits solaires : chaque bâtiment fait sa propre électricité, jour et nuit", ["D2"], ""),
   ("C2", "Diplomatie spatiale", "Centre de gestion urbaine", [], "M", E, "Ouvre l'agence commune : la moitié du coût des missions payée par l'allié", ["A3"], ""),
   ("D1", "Agriculture de précision", "Centre de données", [], "M", N, "Des robots font la moitié du travail des champs, avec 2 fois moins d'eau", ["B2"], ""),
   ("D2", "IA logistique", "Centre de calcul IA", [], "M", T, "Ouvre le camion autonome : il roule jour et nuit, 2 fois plus de livraisons", ["B2", "C1"], "IA_LOGISTIQUE"),
   ("D3", "Bâtiments imprimés", "Centre de robotique", [], "M", C, "Construction 3 fois plus rapide", ["A2"], ""),
   ("D4", "IA scientifique", "Centre de calcul IA", [], "G", S, "3 recherches en même temps", ["A4"], "IA_SCIENTIFIQUE"),
   ("D5", "IA médicale", "Centre de calcul IA", [], "M", H, "Chaque hôpital soigne 2 fois plus de patients", ["A4"], "IA_MEDICALE"),
   ("E1", "Drones", "Centre de robotique", ["A2"], "M", K, "Ouvre le drone : il éclaire et frappe sans pilote", ["E2"], ""),
   ("E2", "Commandement assisté", "Centre de cyberdéfense", [], "M", K, "Unités proches : elles visent ensemble, dégâts + 25 %", ["E1"], "IA_MILITAIRE")],
  oblig=["A1", "A2", "A3", "Centre de robotique", "Usine robotisée", "Centre de données"],
  regles=[("IA industrielle et IA embarquée connues.", ["A1", "A2"]), ("Centre de robotique, usine robotisée et centre de données.", ["Centre de robotique", "Usine robotisée", "Centre de données"]),
   ("Trois lancements réussis avec un lanceur réutilisable ★.", ["A3"])],
  choix=2, voies=[("Une cyberattaque repoussée ★ (exercice lancé par le joueur)", ["B1"]), ("Un système de positionnement", ["B2"]),
   ("Un accord spatial avec une autre civilisation ★", ["Agence spatiale commune"]), ("Lithium, cobalt et nickel livrés, par gisement ou par contrat", ["C1"])]),

 dict(n="X", nom="Exploitation spatiale", base="Centre spatial", unite="3 000 crédits + 1 000 silicium", jours=6, pop="22 000",
  depart="Aller dans l'espace ne coûte plus une fortune. Il faut maintenant y travailler. Technologies plausibles.",
  bats=[
   ("Centre spatial", [], "Bâtiment principal", "CENTRE_SPATIAL"),
   ("Base lunaire", ["A1"], "Premier lieu de vie hors Terre : loge 8 astronautes", "BASE_LUNAIRE"),
   ("Mine d'astéroïdes", ["A2"], "Métal pour les alliages", "MINE_ASTEROIDES"),
   ("Réacteur nucléaire spatial", ["A3"], "Énergie loin du Soleil", "REACTEUR_NUCLEAIRE_SPATIAL"),
   ("Habitat orbital", ["A1"], "Loge 4 astronautes", "HABITAT_ORBITAL"),
   ("Port orbital", ["A1"], "Accueille les vaisseaux", "PORT_ORBITAL"),
   ("Usine de composants", ["Base lunaire"], "Fait les alliages et les pièces sur place", "USINE_COMPOSANTS"),
   ("Chantier naval orbital", ["Port orbital", "B1"], "Construit les vaisseaux en orbite", "CHANTIER_NAVAL_ORBITAL"),
   ("Serre", ["Base lunaire"], "Nourriture hors Terre", "SERRE"),
   ("Module médical", ["Habitat orbital"], "Soigne en orbite", "MODULE_MEDICAL"),
   ("Raffinerie", ["A2"], "Transforme la glace en carburant", "RAFFINERIE")],
  evos=[
   ("A1", "Exploration", "Centre spatial", [], "M", S, "Ouvre la sonde : elle révèle les gisements d'un monde entier", ["A2"], "EXPLORATION"),
   ("A2", "Extraction", "Base lunaire", [], "G", M, "Ouvre la mine d'astéroïdes : 1 mine donne autant de métal que 10 sur Terre", ["B1"], "EXTRACTION"),
   ("A3", "Énergie spatiale", "Centre spatial", ["A1"], "M", G, "Ouvre le réacteur : 3 fois l'énergie des panneaux, même pendant la nuit lunaire", ["A4"], "ENERGIE"),
   ("A4", "Habitats", "Habitat orbital", [], "M", C, "12 astronautes par habitat au lieu de 4, la moitié de l'air et de l'eau recyclée", ["C1"], "HABITATS"),
   ("A5", "Logistique orbitale", "Port orbital", [], "M", T, "Charge des cargos × 2", ["C3"], "LOGISTIQUE"),
   ("B1", "Métallurgie spatiale", "Usine de composants", [], "M", M, "Bases spatiales 50 % moins chères, bâties avec les matériaux trouvés sur place", ["A2"], "METALLURGIE"),
   ("B2", "Assemblage en orbite", "Chantier naval orbital", [], "M", T, "Ouvre le vaisseau interplanétaire ; vaisseaux construits 2 fois plus vite", ["A5"], "INDUSTRIE"),
   ("C1", "Cultures sous serre", "Serre", [], "M", N, "1 serre nourrit 20 personnes au lieu de 5", ["A4"], ""),
   ("C2", "Médecine spatiale", "Module médical", [], "M", H, "Séjours hors Terre 2 fois plus longs", ["A4"], ""),
   ("C3", "Carburant local", "Raffinerie", [], "M", T, "Trajets entre mondes 50 % moins chers", ["A5"], ""),
   ("D1", "Robotique", "Base lunaire", [], "M", C, "Ouvre le robot constructeur : il bâtit sans astronaute", ["D2"], "ROBOTIQUE"),
   ("D2", "Informatique spatiale", "Centre spatial", ["A1"], "M", S, "Un opérateur dirige 3 robots au lieu de 1", ["D1"], "INFORMATIQUE_SPATIALE"),
   ("E1", "Protection orbitale", "Port orbital", [], "M", K, "Ouvre le vaisseau de garde : débris et attaques arrêtés avant l'impact", ["A5"], "")],
  oblig=["A1", "A2", "A3", "A4", "A5", "Mine d'astéroïdes", "Usine de composants", "Réacteur nucléaire spatial", "Chantier naval orbital"],
  regles=[("Trois mondes cartographiés et une mine hors Terre.", ["A1", "Mine d'astéroïdes"]), ("Matériaux produits sur place et énergie durable dans l'espace.", ["B1", "Usine de composants", "Réacteur nucléaire spatial"]),
   ("Cinq vaisseaux de transport, un port et un chantier en orbite.", ["Port orbital", "Chantier naval orbital"]), ("Un habitat occupé qui produit la moitié de ce qu'il consomme.", ["Habitat orbital", "A4"])],
  choix=2, voies=[("Une serre en production", ["Serre"]), ("Un vaisseau interplanétaire assemblé en orbite", ["B2"]),
   ("Un module médical", ["Module médical"]), ("Une raffinerie de carburant", ["Raffinerie"])]),

 dict(n="XI", nom="Colonisation planétaire", base="Centre administratif planétaire", unite="5 000 crédits + 2 000 alliages", jours=8, pop="25 000, dont 3 000 hors Terre",
  depart="Des gens ne viennent plus travailler hors de la Terre : ils viennent y vivre. Technologies plausibles ou spéculatives.",
  bats=[
   ("Centre administratif planétaire", [], "Bâtiment principal de chaque monde", "CENTRE_ADMINISTRATIF_PLANETAIRE"),
   ("Habitat pressurisé", [], "Loge 50 colons", "HABITAT_PRESSURISE"),
   ("Dôme urbain", ["A1"], "Un quartier à l'air libre sous une voûte", "DOME_URBAIN"),
   ("Complexe industriel", [], "Fait des composants avec les matériaux locaux", "COMPLEXE_INDUSTRIEL"),
   ("Ferme verticale", [], "Nourriture sous abri", "FERME_VERTICALE"),
   ("Laboratoire de propulsion", ["A2"], "Prépare le voyage vers d'autres étoiles", ""),
   ("Centre de terraformation", ["A3"], "Change l'atmosphère, lentement", "CENTRE_TERRAFORMATION"),
   ("Université", [], "Forme et cherche sur place", "UNIVERSITE"),
   ("Réservoir", [], "Eau et air de secours", "RESERVOIR"),
   ("Hôpital", [], "Soigne les colons", "HOPITAL"),
   ("Terminal de passagers", [], "Relie les mondes", "TERMINAL_PASSAGERS"),
   ("Centre de sécurité", [], "Protège la colonie", "CENTRE_SECURITE")],
  evos=[
   ("A1", "Voûtes pressurisées", "Centre administratif planétaire", [], "G", C, "Ouvre le dôme urbain : 500 habitants, comme 10 habitats", ["A2"], ""),
   ("A2", "Industrie locale", "Complexe industriel", [], "G", M, "Construction hors Terre 75 % moins chère", ["A1", "A4"], ""),
   ("A3", "Cultures en étages", "Ferme verticale", [], "M", N, "Récolte sous abri × 4", ["B2"], ""),
   ("A4", "Robots bâtisseurs lourds", "Complexe industriel", [], "M", C, "Chantiers 3 fois plus rapides", ["A2"], ""),
   ("A5", "Propulsion avancée", "Laboratoire de propulsion", [], "G", T, "Trajets entre mondes 2 fois plus rapides ; ouvre la sonde interstellaire", ["C2"], ""),
   ("A6", "Terraformation", "Centre de terraformation", [], "G", N, "Ouvre les champs en plein air sur ce monde, après une longue attente", ["A3"], "TERRAFORMATION"),
   ("B1", "Enseignement colonial", "Université", [], "M", S, "Ouvre la recherche sur ce monde, sans passer par la Terre", ["A5"], ""),
   ("B2", "Recyclage complet", "Réservoir", [], "M", N, "Une colonie tient 25 jours sans ravitaillement au lieu de 5", ["A3"], ""),
   ("C1", "Gouvernement planétaire", "Centre administratif planétaire", [], "M", S, "Production + 25 % ; chaque monde dirige seul ses chantiers", ["C2"], ""),
   ("C2", "Lignes interplanétaires", "Terminal de passagers", [], "M", E, "Ouvre la ligne régulière : colons et marchandises circulent sans ordre du joueur, arrivées × 2", ["A5"], ""),
   ("D1", "Prévision des tempêtes", "Centre de terraformation", [], "M", H, "Tempêtes connues 3 jours à l'avance : les colons s'abritent à temps", ["A6"], ""),
   ("D2", "Médecine coloniale", "Hôpital", [], "M", H, "Naissances hors Terre + 50 %", ["A1"], ""),
   ("E1", "Garde planétaire", "Centre de sécurité", [], "M", K, "Ouvre la patrouille : un incident de sécurité réglé 2 fois plus vite", ["C1"], "")],
  oblig=["A1", "A2", "A3", "A4", "A5", "Dôme urbain"],
  regles=[("Trois colonies permanentes.", []), ("Industrie, énergie, agriculture, transports et robots dans ces colonies.", ["A2", "A3", "A4"]),
   ("Un dôme habitable durablement.", ["Dôme urbain"]), ("Une sonde interstellaire partie.", ["A5"])],
  choix=2, voies=[("Une université hors Terre", ["B1"]), ("Une colonie avec 25 jours de réserves", ["B2"]),
   ("Un gouvernement planétaire et une population satisfaite", ["C1"]), ("Deux mondes reliés par une ligne régulière", ["C2"])]),

 dict(n="XII", nom="Ère interstellaire", base="Commandement de système", unite="8 000 crédits + 4 000 composants", jours=0, pop="",
  depart="La sonde a trouvé d'autres mondes. Il faut maintenant y envoyer des gens. Technologies spéculatives ; la branche F est de la fiction.",
  bats=[
   ("Commandement de système", [], "Bâtiment principal", "COMMANDEMENT_SYSTEME"),
   ("Station orbitale interstellaire", [], "Départ des grands voyages", "STATION_ORBITALE_INTERSTELLAIRE"),
   ("Usine de structures", [], "Pièces géantes", "USINE_STRUCTURES"),
   ("Chantier naval interstellaire", ["A1"], "Vaisseaux interstellaires", "CHANTIER_NAVAL"),
   ("Observatoire interstellaire", [], "Étudie les autres étoiles", "OBSERVATOIRE_INTERSTELLAIRE"),
   ("Base de débarquement", ["A3"], "Premier camp sur un nouveau monde", "BASE_DEBARQUEMENT"),
   ("Base de colonisation", ["Base de débarquement"], "Le camp devient une ville", "BASE_COLONISATION"),
   ("Avant-poste scientifique", ["B1"], "Recherche dans un autre système", "AVANT_POSTE_SCIENTIFIQUE")],
  evos=[
   ("A1", "Fusion nucléaire", "Commandement de système", [], "G", G, "Énergie × 5 ; ouvre le chantier naval interstellaire", ["A2"], "FUSION_NUCLEAIRE"),
   ("A2", "Propulsion nucléaire électrique", "Station orbitale interstellaire", [], "M", T, "Trajets dans le système 2 fois plus rapides", ["A1"], "PROPULSION_NUCLEAIRE_ELECTRIQUE"),
   ("A3", "Vaisseau de génération", "Chantier naval interstellaire", [], "G", C, "Ouvre le vaisseau-monde : 1 000 colons vivent à bord pendant le voyage", ["C1"], ""),
   ("A4", "Structures géantes", "Usine de structures", [], "M", M, "Vaisseaux et stations 50 % moins chers", ["A3"], ""),
   ("B1", "Voile propulsée par laser", "Observatoire interstellaire", [], "M", S, "Ouvre la sonde rapide : elle révèle un système voisin et ses mondes habitables", ["A3"], "VOILE_PROPULSEE_PAR_LASER"),
   ("B2", "Science à distance", "Avant-poste scientifique", [], "M", S, "Ouvre une recherche en même temps de plus par système exploré, 3 au plus", ["B1"], ""),
   ("C1", "Écosystèmes fermés", "Station orbitale interstellaire", [], "M", N, "Vaisseaux et colonies se nourrissent à 100 %", ["A3"], ""),
   ("C2", "Fondation autonome", "Base de colonisation", [], "M", C, "Une nouvelle colonie commence avec 5 bâtiments déjà debout", ["C1"], ""),
   ("D1", "Convois interstellaires", "Station orbitale interstellaire", ["A3"], "M", E, "Ouvre la route entre étoiles : chaque système relié rapporte 25 % de plus", ["A2"], ""),
   ("E1", "Escorte", "Chantier naval interstellaire", [], "M", K, "Ouvre l'escorteur : les convois passent les zones dangereuses", ["D1"], ""),
   ("F1", "Antimatière", "Observatoire interstellaire", ["A1"], "G", T, "Voyages entre étoiles 2 fois plus courts", ["A3"], "ANTIMATIERE"),
   ("F2", "Trous de ver artificiels (fiction)", "Observatoire interstellaire", ["F1"], "G", T, "Ouvre le passage immédiat entre deux systèmes reliés", ["D1"], "TROUS_VER_ARTIFICIELS")],
  oblig=[], regles=[], choix=0, voies=[]),
]

# Zones, dans l'ordre d'ouverture : (nom, âge, moment, habitants ou None = dès l'entrée dans l'âge, demande, pourquoi, pouvoir, effet du pouvoir)
ZONES = [
 ("Agricole", "III", "Début de l'Âge III", None, ["Grenier"], "Trop de champs à poser un par un", "Grande moisson", "Tous les champs sont récoltés tout de suite"),
 ("Résidentielle", "III", "Milieu de l'Âge III", 600, ["Centre administratif", "A2"], "Des dizaines de maisons à placer", "Appel aux familles", "Arrivées × 2 pendant 5 jours"),
 ("Commerciale", "IV", "Âge IV", None, ["Grande Halle"], "Les villes marchandes et leurs foires", "Foire", "Ventes × 2 pendant 5 jours ; les caravanes de toutes les villes connues arrivent"),
 ("Industrielle", "V", "Âge V", None, ["Manufacture royale"], "Les manufactures remplacent les ateliers", "Grande commande", "Production × 2 pendant 5 jours, mais 2 fois plus de matières utilisées"),
 ("Bureaux", "VI", "Âge VI", None, ["Centre de transmissions", "B2"], "Le télégraphe permet de diriger loin de l'usine", "Grand projet", "La prochaine recherche prend 2 fois moins de temps")]

SEUILS_NOUVEAU_MONDE = [30, 60, 100, 200, 350]   # ★ habitants pour ouvrir chaque zone sur un nouveau monde

# Formes du monument de chaque zone, d'âge en âge ; « * » = nouvelle forme, absente des bâtiments.
# La ville de départ garde ses formes de l'Âge IX ; à partir de l'Âge X, chaque nouveau monde a les siennes.
MONUMENTS = {
 "III": ["Grenier", "Centre administratif"],
 "IV": ["Moulin", "Bâtiment administratif", "Grande Halle"],
 "V": ["*Ferme royale", "Hôtel de ville", "*Bourse", "Manufacture royale"],
 "VI": ["*Halle aux grains", "Préfecture", "*Grand magasin", "Usine sidérurgique", "Centre de transmissions"],
 "VII": ["*Ferme mécanisée", "Centre de contrôle", "*Palais des expositions", "Usine de moteurs", "Centre radio"],
 "VIII": ["Coopérative agricole", "Centre de gouvernement", "*Centre commercial", "Usine de semi-conducteurs", "Centre de recherche informatique"],
 "IX": ["*Ferme verticale", "Centre de gestion urbaine", "*Marché numérique", "Usine robotisée", "Centre de données"]}
MONUMENTS_NOUVEAU_MONDE = {
 "X": ["Serre", "Base lunaire", "*Marché colonial", "Usine de composants", "*Contrôle de mission"],
 "XI": ["Ferme verticale", "Centre administratif planétaire", "*Marché colonial", "Complexe industriel", "Laboratoire de propulsion"],
 "XII": ["*Arche des semences", "Centre administratif planétaire", "*Marché colonial", "Usine de structures", "Observatoire interstellaire"]}
EN_ORBITE = {"Habitat orbital", "Port orbital", "Chantier naval orbital", "Station orbitale interstellaire", "Module médical"}
ATTENTE = 15   # jours entre deux pouvoirs d'un même monument

# Le marché : chaque forme ajoute une fonction et garde les précédentes. (forme, nom de la fonction, ce qui se passe, gain)
MARCHE = {
 "III": ("Marché", "La part", "Les paysans y apportent leurs récoltes, les habitants viennent s'y nourrir", "Votre part : {parts} %, au choix"),
 "IV": ("Grande Halle", "Commandes", "Un marchand demande par exemple 200 pains en 5 jours", "Payé 2 fois le prix"),
 "V": ("Bourse", "Contrats", "Une livraison chaque jour, à prix fixe", "Ce que votre terre n'a pas arrive quand même"),
 "VI": ("Grand magasin", "Rayons", "Les habitants achètent les produits de vos usines", "Ville plus contente, arrivées + 25 %"),
 "VII": ("Palais des expositions", "Exposition universelle", "Une fois par âge, la ville présente ses inventions", "Une recherche à moitié prix, sauf le passage d'âge"),
 "VIII": ("Centre commercial", "Visiteurs", "Des voyageurs et les habitants de vos autres villes viennent dépenser", "De l'argent sans vendre vos ressources"),
 "IX": ("Marché numérique", "Achat automatique", "Le marché achète seul quand un compteur passe sous votre seuil", "0 rupture de stock tant qu'il reste de l'argent"),
 "X": ("Marché colonial", "Échanges entre mondes", "Vos mondes s'envoient ce qu'ils ont en trop", "Le surplus d'un monde nourrit l'autre")}
PARTS = [(10, "habitants contents"), (20, "ni contents ni mécontents"), (30, "habitants mécontents")]   # % versés au joueur
CONTRATS = ("V", 1.5)                # âge de la fonction ; ★ prix d'une matière sous contrat, par rapport au marché

# « S'installer » : un travailleur dirigé devient habitant d'une zone. Durées en jours.
SEUL_APRES = .5                      # sans rien à faire, il y va seul après ce temps
TOUJOURS_DIRIGES = 8                 # ★ ce départ tout seul s'arrête quand il ne reste que ce nombre de travailleurs dirigés
AIDE = ("Coup de main", 10, 2)       # ★ nom, habitants rendus au joueur, durée ; avant l'âge des équipes seulement

# Transformation rue par rue : durée pour toute la ville ★, quelle que soit sa taille ; métier le plus courant à partir de chaque âge.
TRANSFORMATION = 4
METIERS = {"III": "paysan", "VI": "ouvrier", "VIII": "technicien", "IX": "opérateur de robots"}
ECOLE = ("VI", "École publique")
APPRENDRE = (2, 1)                   # ★ jours pour changer de métier, sans puis avec l'école

# Équipes dirigées par le joueur à partir de l'Âge VI : (nom, clic droit sur, résultat, bâtiment de départ, où est ce bâtiment)
# « arbre » = bâtiment de l'Âge VI ; « base » = bâtiment principal de l'âge ★
EQUIPES = [
 ("Pompiers", "Un incendie", "Ils l'éteignent", "Caserne de pompiers", "arbre"),
 ("Police", "Un cambriolage, une rue", "Elle arrête les voleurs ou patrouille", "Commissariat", "arbre"),
 ("Hôpital", "Un malade, un accident", "L'ambulance soigne et ramène", "Hôpital", "arbre"),
 ("Éboueurs", "Un quartier entier", "Ils y font leur tournée", "Décharge", "arbre"),
 ("Militaires", "Un ennemi, un lieu", "Ils attaquent ou défendent", "Fort moderne", "arbre"),
 ("Ouvriers des travaux publics", "Un chantier, un bâtiment abîmé", "Ils bâtissent ou réparent", "Préfecture", "base")]
EQUIPES_AGE = "VI"

# Quatre compteurs, du début à la fin : (forme de l'âge, d'où elle vient). Source : un bâtiment, ou l'un des trois mots ci-dessous.
SOURCES = {"main": "ramassé à la main", "champs": "champs, élevage, pêche", "ventes": "ventes et impôts"}
COMPTEURS = ["Nourriture", "Énergie", "Matériaux", "Argent"]
RESSOURCES = {
 "I": [("Viande, poisson, baies", "main"), ("Bois", "main"), ("Pierre", "main"), ("Aucun : on échange", "main")],
 "II": [("Blé, viande, lait", "champs"), ("Bois", "main"), ("Pierre, cuivre", "main"), ("Or", "main")],
 "III": [("Pain, huile", "champs"), ("Bois", "main"), ("Pierre, fer", "Forge"), ("Pièces", "Marché")],
 "IV": [("Farine, poisson", "champs"), ("Bois", "main"), ("Pierre, fer", "Forge"), ("Pièces", "Grande Halle")],
 "V": [("Produits des marchés", "champs"), ("Bois", "main"), ("Fer", "Fonderie royale"), ("Pièces", "ventes")],
 "VI": [("Conserves", "champs"), ("Charbon", "Mine de charbon"), ("Acier", "Usine sidérurgique"), ("Billets", "ventes")],
 "VII": [("Lait et viande d'usine", "champs"), ("Pétrole", "Puits de pétrole"), ("Acier", "Usine sidérurgique"), ("Billets", "ventes")],
 "VIII": [("Produits surgelés", "champs"), ("Électricité", "Centrale électrique"), ("Silicium", "Usine de semi-conducteurs"), ("Billets", "ventes")],
 "IX": [("Produits des fermes connectées", "champs"), ("Électricité, soleil", "Centrale électrique"), ("Silicium", "Usine de semi-conducteurs"), ("Crédits", "ventes")],
 "X": [("Produits des serres", "champs"), ("Réacteur", "Réacteur nucléaire spatial"), ("Alliages", "Usine de composants"), ("Crédits", "ventes")],
 "XI": [("Produits des fermes verticales", "champs"), ("Réacteur", "Réacteur nucléaire spatial"), ("Composants", "Complexe industriel"), ("Crédits", "ventes")],
 "XII": [("Écosystèmes fermés", "champs"), ("Fusion", "Commandement de système"), ("Composants", "Usine de structures"), ("Crédits", "ventes")]}
GISEMENTS = "terres rares, uranium, lithium, cobalt et nickel"
# Ce qu'une carte peut ne pas avoir : (matière, premier âge qui en a besoin)
MANQUES = [("charbon", "V"), ("pétrole", "VI"), ("uranium", "VII"), ("terres rares", "VIII"), ("lithium", "IX"), ("cobalt", "IX"), ("nickel", "IX")]

# Part des travailleurs aux champs visée ★, et ce que chaque évolution fait gagner par paysan (elles se multiplient).
AUX_CHAMPS = {"III": 8 / 10, "IV": 6 / 10, "V": 5 / 10, "VI": 3 / 10, "VII": 1 / 10, "VIII": 1 / 20, "IX": 1 / 40}
PAR_PAYSAN = {("III", "D4"): 1.25, ("IV", "B1"): 1.25, ("IV", "B2"): 1.25, ("V", "A4"): 1.25, ("VI", "D1"): 1.25, ("VII", "D1"): 3, ("VIII", "D1"): 2, ("IX", "D1"): 2}
# Durée des recherches multipliée par ; toutes ensemble, jamais plus de 4 fois plus vite.
DUREE_RECHERCHE = {("I", "A5"): .75, ("III", "B1"): .75, ("IV", "B3"): .75, ("VIII", "C3"): .67}

# Date affichée à l'entrée de chaque âge ★ : entre deux âges, des générations passent.
DATES = {"I": -12000, "II": -8000, "III": -800, "IV": 500, "V": 1450, "VI": 1800, "VII": 1914, "VIII": 1945, "IX": 2000, "X": 2040, "XI": 2100, "XII": 2300}

# ◆ : demande d'autres civilisations. Jamais obligatoire.
AUTRES_CIVILISATIONS = {("III", "D3"), ("IX", "C2"), ("IX", "Agence spatiale commune"), ("fin", "Fédération"), ("fin", "Conquête")}

# (âge, bâtiment) : (âge, bâtiment) dont il est la nouvelle forme. Le bâtiment principal et les monuments suivent leur propre suite.
VIENT_DE = {
 ("II", "Grenier communautaire"): ("I", "Grenier communautaire"), ("II", "Champ"): ("I", "Parcelles agricoles primitives"), ("II", "Enclos d'élevage"): ("I", "Ferme d'élevage primitive"),
 ("III", "Grenier"): ("II", "Grenier communautaire"), ("III", "Forge"): ("II", "Atelier de métallurgie primitive"), ("III", "Rempart"): ("II", "Palissade"),
 ("IV", "Marché"): ("III", "Marché"), ("IV", "Forge"): ("III", "Forge"),
 ("V", "Fonderie royale"): ("IV", "Forge"), ("V", "Manufacture royale"): ("IV", "Atelier"), ("V", "Grand arsenal naval"): ("IV", "Chantier naval"),
 ("V", "Fonderie d'artillerie"): ("IV", "Arsenal"), ("V", "Forteresse bastionnée"): ("IV", "Château fort"),
 ("VI", "Manufacture d'armes"): ("V", "Manufacture d'armes"), ("VI", "Fort moderne"): ("V", "Forteresse bastionnée"),
 ("VII", "Hôpital"): ("VI", "Hôpital"), ("VII", "Usine de chars"): ("VI", "Manufacture d'armes"), ("VII", "Port militaire"): ("V", "Grand arsenal naval"),
 ("VIII", "Centre radar"): ("VII", "Poste radar"), ("VIII", "Base aérienne"): ("VII", "Base aérienne"), ("VIII", "Centrale électrique"): ("VI", "Centrale électrique"),
 ("IX", "Centre de lancement"): ("VIII", "Base de lancement"),
 ("XII", "Chantier naval interstellaire"): ("X", "Chantier naval orbital"), ("XII", "Station orbitale interstellaire"): ("X", "Port orbital")}
# Même nom qu'un bâtiment plus ancien, mais construit à part, sur un nouveau monde.
NOUVEAU_MONDE = {("XI", "Université"), ("XI", "Hôpital")}

# Fiches civ-1 regroupées avec une autre : (âge, genre, fiche, où elle est passée)
REGROUPES = [
 ("II", "TEC", "SELECTION_CULTURES", "Sélection des semences (Âge I), même gain"),
 ("V", "TEC", "METALLURGIE", "Métallurgie (Âge IV) et Fonderie royale (Âge V)"),
 ("VI", "BAT", "HAUT_FOURNEAU", "Usine sidérurgique, son premier aspect"),
 ("III", "BAT", "QUARTIER_RESIDENTIEL", "Aspect de la zone résidentielle à l'Âge III"),
 ("VI", "BAT", "QUARTIER_OUVRIER", "Aspect de la zone résidentielle à l'Âge VI"),
 ("XII", "BAT", "COMPLEXE_RESIDENTIEL", "Aspect de la zone résidentielle à l'Âge XII")]

VICTOIRES = [
 ("Expansion", "Une ville permanente dans 3 systèmes"), ("Science", "5 systèmes étudiés et un avant-poste dans chacun"),
 ("Économie", "4 routes entre étoiles bénéficiaires"), ("Démographie", "50 000 habitants, dont la moitié hors de la Terre"),
 ("Industrie", "Un vaisseau-monde construit entièrement hors de la Terre"), ("Fédération", "Toutes les civilisations encore présentes alliées"),
 ("Technologie", "Toutes les évolutions des branches A à D recherchées"), ("Conquête", "Tous les centres principaux adverses pris")]
