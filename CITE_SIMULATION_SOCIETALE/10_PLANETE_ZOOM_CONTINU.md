# 10 — Planète aléatoire et zoom continu jusqu'à la ville

Note de conception, 20 déc. 2026. Demande du propriétaire : quadriller une planète aléatoire et zoomer, en passant par tous les niveaux, jusqu'à un carré de 128 × 128 cases simulé, qui est la vue CITÉ. Ce document décrit le principe. Il ne fixe aucun chiffre de jeu : tous les seuils marqués [PI] sont des propositions initiales, à régler en mesurant.

État : proposition. Rien n'est codé, sauf le socle (étape 1 : taille de carte 64, 96 ou 128 au choix de la nouvelle partie).

## 1. Objectif

- Une planète générée depuis une graine. La même graine donne toujours la même planète.
- Un zoom continu de l'orbite jusqu'à la rue, sans écran de chargement ni vues séparées.
- Au dernier niveau, un carré de 128 × 128 cases de 12 m (1,54 km de côté) est une ville CITÉ complète : simulation sociale, trafic, piétons.
- Plusieurs villes sur la même planète, chacune simulée en détail quand on la regarde, et en résumé sinon.

Hors du champ de cette note : combat, diplomatie entre joueurs, multijoueur.

## 2. Découpage de la planète : cube gonflé et arbre en quatre

**Le cube gonflé (« cube-sphere »).** La sphère est la projection d'un cube : 6 faces carrées. Chaque point d'une face est poussé vers la surface de la sphère. Avantages sur une grille en latitude et longitude :
- les carrés gardent à peu près la même surface partout (voir l'écart plus bas) ;
- aucun pôle où les cases se pincent ;
- chaque face est une grille carrée ordinaire, comme la carte CITÉ.

**L'arbre en quatre (« quadtree »).** Chaque face est le niveau 0. Un carré du niveau k se divise en 4 carrés du niveau k + 1. Le niveau le plus fin, L, est le carré de 128 × 128 cases.

**L'adresse d'un carré** : (face, niveau, x, y), avec x et y entre 0 et 2^niveau − 1. Elle sert de clé partout : génération, cache, sauvegarde.

**Le nombre de niveaux fixe le rayon.** La face d'un cube-sphere couvre un quart de tour, soit π × R / 2 de côté. Pour que le carré du niveau L mesure exactement 128 cases de 12 m (1,536 km), le générateur tire L, puis en déduit le rayon : R = 1,536 km × 2^L × 2 ÷ π. La planète compte alors 6 × 4^L carrés de ville.

| Niveau le plus fin L | Côté d'une face | Rayon | Carrés de 128 sur la planète |
|---|---|---|---|
| 4 | 25 km | 16 km | 1 536 |
| 5 | 49 km | 31 km | 6 144 |
| 6 | 98 km | 63 km | 24 576 |
| 7 | 197 km | 125 km | 98 304 |
| 8 | 393 km | 250 km | 393 216 |
| 10 | 1 573 km | 1 000 km | 6,3 millions |
| 13 | 12 583 km | 8 000 km | 403 millions |

Le zoom traverse donc L + 1 niveaux, de la face entière au carré de ville. Les carrés ne sont pas tous exactement égaux sur la sphère (écart d'environ 1,5 entre le plus grand et le plus petit avec une projection simple, beaucoup moins avec une projection « équi-surface »). Le carré de ville est donc légèrement déformé : à son échelle, l'écart est inférieur à 1 % et on l'ignore.

## 3. Le zoom continu

**Principe : le terrain affiché est une sélection de carrés de l'arbre.** À chaque image :
1. on part des 6 faces ;
2. on divise un carré si sa taille à l'écran dépasse un seuil (par exemple 256 pixels [PI]) ;
3. on regroupe les 4 enfants d'un carré quand ils redeviennent assez petits.

Quelle que soit la taille de la planète, on n'affiche que quelques centaines de carrés : beaucoup de petits sous la caméra, de grands au loin.

**Les coutures.** Deux carrés voisins de niveaux différents n'ont pas le même nombre de sommets sur leur bord commun. On les raccorde avec des « jupes » (bords rabattus vers le bas) ou en forçant les bords du carré fin à suivre ceux du carré grossier. Les jupes sont plus simples et suffisent à cette échelle.

**Les fondus.** Le relief d'un carré enfant est d'abord affiché à la hauteur de son parent, puis rejoint sa propre hauteur en environ 0,3 s [PI]. Il n'y a pas de saut visible au moment de la division.

**Ce que l'on voit selon l'altitude de la caméra** (seuils [PI]) :

| Altitude | Contenu affiché |
|---|---|
| plus de 2 000 km | planète entière, océans, continents, nuages, couleur des climats |
| 2 000 à 100 km | relief, grands fleuves, déserts, glaces, villes en taches lumineuses la nuit |
| 100 à 10 km | relief fin, forêts, routes principales entre villes, contours des villes |
| 10 à 2 km | quartiers simplifiés (volumes), routes, champs |
| moins de 2 km | ville CITÉ : bâtiments, voitures, piétons, interface de gestion |

Le dernier palier est le seul où le jeu actuel prend le relais. Les autres sont nouveaux.

**L'entrée dans une ville.** Sous environ 2 km [PI] au-dessus d'un carré du niveau L :
- si une ville y existe, sa scène CITÉ est chargée en arrière-plan pendant la descente, puis affichée ;
- sinon, le joueur peut y fonder une ville. Une nouvelle partie de taille 128 est créée, avec le terrain de cet endroit.

## 4. Génération depuis la graine

**Une fonction de bruit 3D sur la sphère.** On évalue le bruit au point (x, y, z) de la sphère, pas sur la face du cube : les bords des faces se raccordent donc sans couture.

Champs générés, du plus grossier au plus fin :
1. **continents** : bruit à basse fréquence, seuil pour le niveau de la mer (part d'océan tirée au hasard, de 30 à 80 % [PI]) ;
2. **relief** : bruit fractal (« fBm ») avec des crêtes de montagnes (« ridged noise ») ;
3. **température** : selon la latitude, l'altitude et le bruit ;
4. **humidité** : selon la distance à la mer, les vents dominants (par bandes de latitude) et le bruit ;
5. **biomes** : tableau (température, humidité) → toundra, forêt, prairie, désert, savane, etc. ;
6. **fleuves** : tracés au niveau des régions, en suivant la pente depuis les sources en montagne jusqu'à la mer ;
7. **ressources** : bruit et règles (minerai en montagne, terres fertiles près des fleuves, etc.).

**La règle de cohérence entre niveaux.** Un carré enfant affine son parent, sans jamais le contredire :
- la hauteur moyenne des 4 enfants égale la hauteur du parent, à une petite tolérance près ;
- le type majoritaire (mer, terre, montagne) d'un carré se retrouve chez ses enfants.

On l'obtient en évaluant le même bruit, avec plus d'octaves aux niveaux fins. Les octaves ajoutées ont une amplitude décroissante et une moyenne nulle.

**Le passage au terrain CITÉ.** Pour un carré du niveau L, on échantillonne les champs sur 128 × 128 cases et la marge décorative autour. On les convertit en types de case du jeu actuel (plaine, eau, colline) et en relief pour Terrain3D. C'est le seul raccord avec le code actuel : `_terrain_at()` lirait les champs de la planète au lieu de son bruit propre.

## 5. Simulation à plusieurs vitesses

| Niveau | Ce qui est simulé | Fréquence [PI] |
|---|---|---|
| Ville regardée | tout le jeu actuel : personnes, ménages, entreprises, trafic, services | chaque jour de jeu |
| Ville du joueur non regardée | résumé : population par tranche d'âge, emplois, budget, production, satisfaction, flux entrants et sortants | chaque semaine |
| Région (niveau L − 4 environ, 25 km de côté) | échanges entre villes : routes, commerce, migrations, pollution partagée | chaque mois |
| Planète | climat lent, événements globaux | chaque année |

**Le résumé d'une ville.** Au moment où l'on quitte une ville, on calcule ses agrégats (personnes par âge et par statut, emplois par niveau, stocks, budget, tendances des 30 derniers jours). Pendant l'absence, ils évoluent par des règles simples tirées de ces tendances. Au retour, la ville détaillée reprend son état exact, puis on applique l'écart accumulé :
- naissances et décès appliqués aux ménages existants ;
- arrivées et départs en ménages entiers ;
- argent ajouté ou retiré au grand livre (ledger.gd), avec une ligne « période hors vue ».

C'est le même principe que le rattrapage après une pause du jeu (I-09-01), à plus grande échelle.

**Les villes non jouées** (villages, villes de l'IA, si on en veut) n'existent que sous forme de résumé. Elles sont générées à partir des champs (eau, terres fertiles, routes) et ne deviennent détaillées que si le joueur les reprend.

## 6. Sauvegarde

- **La graine et les paramètres de la planète** : rayon, part d'océan, etc. Quelques octets.
- **Les carrés modifiés seulement.** Une ville est une sauvegarde CITÉ complète (format actuel, avec `map_n` = 128), rangée sous l'adresse de son carré.
- **Les résumés** des villes et des régions qui ont un état.
- Tout le reste est recalculé depuis la graine à chaque visite.

Un fichier de planète contient donc une en-tête, un index (adresse → ville) et les villes. Taille attendue : celle des villes, plus quelques kilo-octets.

## 7. Précision des nombres

Les nombres à virgule de Godot (32 bits par défaut) ont environ 7 chiffres significatifs. À 6 400 km du centre, la précision tombe vers 0,5 m. Les objets tremblent.

Solutions retenues :
- **l'origine flottante** : le monde est recentré sur la caméra dès qu'elle s'éloigne de plus de quelques kilomètres [PI] de l'origine ;
- **les calculs de planète** (adresses, positions des carrés) se font en entiers et en double précision dans les scripts (GDScript calcule ses `float` en 64 bits), puis sont convertis en positions locales relatives à la caméra pour l'affichage ;
- **la ville CITÉ reste dans son repère local**, comme aujourd'hui : la planète est une scène à part, la ville une autre.

À 1,5 km, la courbure est négligeable. Le bord d'un carré est à d² ÷ 2R sous le plan tangent : 3 m pour R = 100 km, 0,05 m pour R = 6 400 km. La ville reste plate.

## 8. Performances (premières estimations à mesurer)

- **Affichage de la planète** : 200 à 600 carrés à l'écran, chacun une grille de 33 × 33 sommets [PI], soit 0,2 à 0,7 million de triangles. C'est compatible avec la GTX 1050 Ti si les ombres restent limitées.
- **Génération d'un carré** : 33 × 33 évaluations de bruit, environ 1 ms en GDScript [PI]. Elle se fait dans un fil de calcul à part, avec un cache des carrés récents.
- **Ville 128** : coût mesuré à l'étape 1. Il conditionne la taille du carré final, qui pourrait aussi rester à 64 ou 96.

## 9. Étapes proposées

1. **Fait, validé par le propriétaire le 20 déc. 2026** : taille de carte 64, 96 ou 128 au choix de la nouvelle partie.
2. **Ce document.**
3. **Fait, validé par le propriétaire le 20 déc. 2026, branche `planete`** : `bench/planete/` (bouton « Planète (prototype) » du menu principal ; test `outils/tests/test_planete.gd`). Réglages retenus [PI] : tuiles de 16 × 16 mailles, division sous 2,6 × leur taille, niveau le plus fin L + 3 (mailles de 12 m), relief réduit sur les petites planètes, horizon calculé. **Prototype séparé du jeu** (`bench/planete/`) : génération depuis la graine, cube-sphere, arbre en quatre, zoom continu de l'orbite au sol, grille affichée. Aucun lien avec la simulation.
4. **Fait, validé par le propriétaire le 20 déc. 2026, branche `planete`** : bouton « Fonder une ville ici » sur le carré choisi (résumé : constructible, eau, relief ; taille 64, 96 ou 128) ; carte de type « Planète » (n° 6, hors de la liste du menu) ; chaque case de 12 m prend l'altitude du point de la planète, à l'échelle réelle ; eau sous le niveau de la mer, relief non constructible à plus de 14 m au-dessus du premier quart des altitudes du carré [PI] ; adresse `planete` dans la sauvegarde (clé facultative) ; graine de la partie tirée de l'adresse. Test `outils/tests/test_fonder.gd`. Non repris : biome (le sol reste celui du jeu), rivières. **Raccord** : au niveau L, ouvrir une nouvelle partie CITÉ 128 dont le terrain vient des champs de la planète.
5. **Fait, validé par le propriétaire le 20 déc. 2026, branche `planete`** : un dossier par planète (`user://planetes/p<graine>_n<niveau>/`) avec la fiche `planete.json` (résumé de chaque ville : nom, population, trésorerie, date de jeu, heure de départ) et un fichier de partie par ville ; ville enregistrée dès sa fondation ; pause → « Retour à la planète » (ville enregistrée, planète rouverte sur son carré) ; villes bordées d'orange sur la planète, Tab pour passer de l'une à l'autre ; « Entrer dans la ville » recharge la partie puis rattrape le temps d'absence (I-09-01 : un jour par minute, 30 au plus) ; le menu « Planète » rouvre la dernière planète jouée. Test `outils/tests/test_villes.gd`. Pas encore : simulation des villes hors de vue pendant qu'on joue une autre (le rattrapage se fait à l'entrée), échanges entre villes (étape 6). **Plusieurs villes** : sauvegarde de planète, résumé d'une ville hors vue, retour avec rattrapage.
6. **Fait, validé par le propriétaire le 20 déc. 2026, branche `planete`** (choix du propriétaire : route payante ; biens, nourriture, électricité et eau ; migrations simples). Module `bench/planete/planete_echanges.gd`. Sur la planète : ville choisie → « Relier à une autre ville » → clic sur une autre ville → « Construire la route » ; distance au plus 10 carrés, 5 000 € par carré entamé [PI], payés par la ville de départ à sa prochaine ouverture (routes déjà commandées déduites de sa trésorerie) ; routes dessinées en arc entre les villes. Pendant qu'on joue une ville, elle échange avec les villes reliées d'après leur résumé (figé quand on les a quittées) : ce qui lui manque en biens et en nourriture est d'abord acheté chez elles (0,9 € et 0,4 € l'unité, contre 1,0 € et 0,5 € à l'extérieur) [PI] ; leur électricité et leur eau libres s'ajoutent à son réseau principal, et seules les unités consommées sont payées (0,5 € et 0,45 € par unité et par mois) [PI] ; la moitié des ménages qui partent pour chômage ou loyer trop lourd vont vers la ville reliée qui a le plus d'emplois libres [PI]. Ce que paie la ville jouée est crédité aux villes vendeuses (même montant). Crédits, ménages (100 au plus par ouverture) et coûts de route attendent dans la fiche de la planète et sont appliqués à l'ouverture de la ville concernée. Ligne « Commerce entre villes » dans la Gestion et le grand livre. Test `outils/tests/test_echanges.gd`. Simplifications : seule la ville jouée achète (une ville hors de vue ne vend que ce que son résumé offrait et n'achète rien) ; une ville reliée ne transmet pas ce qu'elle a elle-même importé ; pas de navetteurs. **Régions** : routes et échanges entre villes, migrations.

7. **Fait, validé par le propriétaire le 22 déc. 2026, branche `systeme`** : système planétaire complet autour de la planète (voir §11).
8. **Fait, validé par le propriétaire le 22 déc. 2026, branche `solaire`** : mode « Système solaire » (voir §12).

Chaque étape aura son tag `avant-…` et passera par la validation du propriétaire.

## 10. Décisions qui reviennent au propriétaire

| Question | Options | Recommandation |
|---|---|---|
| Taille de la planète | fixe, ou tirée dans une plage | niveau L tiré entre 5 et 8 [PI] : rayon de 31 à 250 km, de 6 000 à 390 000 carrés ; assez pour explorer, assez petit pour que la courbure se voie depuis l'orbite basse |
| Taille du carré final | 64, 96 ou 128 cases | 128 si la mesure de l'étape 1 le permet sur le PC, sinon 96 |
| Plusieurs villes du joueur | oui / non | oui, avec simulation résumée hors vue |
| Villes non jouées (IA, villages) | aucune / résumés | résumés seulement, plus tard |
| Peut-on fonder une ville à cheval sur deux carrés ? | non / oui | non : une ville = un carré, ce qui simplifie tout |

## 11. Système planétaire (validé par le propriétaire le 22 déc. 2026)

Demande du propriétaire (22 déc. 2026) : « un système planétaire complet avec soleil, planètes, leurs lunes et autres ». Choix du propriétaire : zoom continu de l'espace au sol ; villes sur les planètes rocheuses et les lunes ; échelle resserrée ; ceinture d'astéroïdes, anneaux des géantes, comètes et ciel étoilé. Point de restauration `avant-systeme`.

**Génération** (`bench/planete/systeme_gen.gd`, tout vient de la graine du système) [PI] :
- une étoile (rayon 5 000 km, couleur tirée) ;
- 3 à 5 planètes rocheuses, première orbite vers 0,6 million de km, chaque orbite 1,62 fois la précédente ; celles avant la maison sont des déserts, celles après des planètes de glace ;
- la **planète maison** garde la graine et le niveau du système : les planètes et villes déjà jouées restent les mêmes, elles deviennent la maison de leur système ;
- une ceinture d'astéroïdes (3 000 points) après les rocheuses ;
- 2 à 3 géantes gazeuses (rayon 1 400 à 3 200 km, bandes de couleur, anneaux 6 fois sur 10) ;
- des lunes : 0 à 2 par rocheuse, 1 à 4 par géante, niveau 5 ou 6 (rayon 31 ou 63 km), sol gris à cratères, sans eau ni air ;
- 2 à 4 comètes sur des orbites très allongées, queue tournée à l'opposé de l'étoile, plus longue près d'elle ;
- les autres corps ont une graine de 100 000 à 999 999 (jamais celle d'une planète seule, qui va de 0 à 99 999).

**Échelle resserrée** : les corps gardent leur vraie taille (celle de la vue planète), les orbites vont de 0,6 million de km (première rocheuse) à 10 à 20 millions de km (dernière géante ; 18,8 pour le système 90003), une année dure 6 minutes de temps réel à 1 million de km et augmente comme la distance puissance 1,5 (loi de Kepler) ; une lune fait le tour de sa planète en une à quelques minutes. Les positions suivent l'heure réelle ; la touche T accélère le temps (×1, ×30, ×300).

**Affichage** : le corps au premier plan garde les tuiles détaillées de l'étape 3 (jusqu'au sol) ; les autres rocheuses et lunes ont un maillage simplifié préparé un par image ; géantes, anneaux, étoile (et son halo), orbites, ceinture et comètes sont dessinés autour. La caméra reste à l'origine de la scène ; positions en nombres 64 bits ; au-delà de 4 000 km, tout est réduit autour de la caméra (uniformément près du point visé, puis en logarithme pour les corps lointains), ce qui garde tailles apparentes, ordre de profondeur et bornes du rendu. Ciel étoilé avec bande laiteuse ; il passe au bleu (ou ocre sur un désert) quand on descend dans l'atmosphère ; pas d'atmosphère sur une lune.

**Zoom continu** : en reculant (au-delà de 8 rayons), la vue bascule progressivement au-dessus du plan des orbites ; marqueurs et noms des corps ; clic sur un corps, ou liste (L), pour y aller en 2,5 s ; touche Origine : vue d'ensemble. Une rocheuse ou une lune passe au premier plan (on peut descendre jusqu'au sol et fonder) ; l'étoile et les géantes sont seulement visées (pas de ville).

**Villes sur les lunes et les autres planètes** : `planete_gen.gd` prend un genre (`desert`, `glace`, `lune` ; vide = la planète d'avant, inchangée) qui change le relief (sol relevé : presque plus de mer sur un désert, aucune sur une lune), les couleurs, les cratères et les noms de biomes. L'adresse d'une ville porte en plus `genre` et `systeme` (graine et niveau de la maison) : dans la demande vers la partie, dans la sauvegarde (clé `planete`, valeurs par défaut pour les anciennes parties : genre vide, système = la planète elle-même), dans la fiche du corps (`systeme`, `genre`), et au retour vers la planète. Le menu « Planète » rouvre le dernier corps joué dans son système. Test `outils/tests/test_systeme.gd`.

**Pas encore** : routes et échanges entre villes de corps différents (les routes restent sur un même corps) ; sol de la ville toujours celui du jeu (le genre change l'eau et le relief, pas les textures) ; ombres et éclipses ; les géantes et l'étoile n'ont pas de surface.

## 12. Mode « Système solaire » (validé par le propriétaire le 22 déc. 2026)

Demande du propriétaire (22 déc. 2026) : « un mode système solaire ». Choix : vrais continents pour la Terre ; échelle réduite, ordre respecté ; villes sur tous les corps solides. Point de restauration `avant-solaire`.

**Accès** : bouton « Système solaire » du menu principal, ou « Aller au système solaire » dans la liste des corps (L) ; « Autre système (au hasard) » pour repartir ailleurs.

**Corps** : Soleil, Mercure, Vénus, Terre et Lune, Mars, ceinture d'astéroïdes, Jupiter (Io, Europe, Ganymède, Callisto), Saturne et ses anneaux (Titan), Uranus, Neptune (Triton), Pluton ; comètes de Halley, Encke et Tchourioumov-Guérassimenko. Graines réservées 2000000 (Terre) à 2000011 : chaque corps a toujours la même surface et ses villes ont leur propre dossier.

**Échelle** [PI] :
- Soleil et géantes : rayons réels divisés par 25,4 (Terre : 250 km) ;
- corps solides : un des quatre rayons permis par les carrés de ville (31, 63, 125, 250 km). L'ordre n'est jamais inversé, mais il y a des égalités : Terre = Vénus ; Mercure = Ganymède = Callisto = Titan ; Lune = Io = Europe = Triton = Pluton ;
- distances au Soleil : 1 million de km × (UA)^0,6 (Mercure 0,57 ; Terre 1 ; Pluton 9,1) ;
- années : vraies durées depuis le §13 (6 minutes par année terrestre à l'origine) ; lunes : distances et tours resserrés, dans le bon ordre.

**Terre** : côtes réelles (`bench/planete/terre_cotes.bin`, distance à la côte sur une grille de 0,25°, fabriquée par `outils/donnees/cotes_terre.py` depuis Natural Earth 1:50m, domaine public) ; grands lacs et Caspienne compris. Climat simplifié : équateur humide, déserts vers 23°, Antarctique et Groenland gelés. Montagnes, collines et profondeurs sont inventées.

**Autres corps** : couleurs, cratères et noms de terrains propres (table `SOLAIRES` de `planete_gen.gd`), reliefs inventés ; aucun liquide, sauf des lacs de méthane sur Titan.

Test `outils/tests/test_solaire.gd`, captures `outils/sondes/capture_solaire.gd`.

**Pas encore** : vraies montagnes et vrais fleuves, noms de pays ou de villes, vraie carte de Mars ou de la Lune ; mêmes règles de ville partout (ni manque d'air, ni gravité).

## 13. Date réelle et rotation (branche `ephemerides`, fusionné dans main le 23 déc. 2026 à la demande du propriétaire)

Demande du propriétaire (22 déc. 2026) : régler « les planètes ne sont pas à leur position réelle du jour et ne tournent pas sur elles-mêmes ». Point de restauration `avant-ephemerides`. Concerne le système solaire ; les systèmes tirés au hasard ne changent pas.

- **Calculs** : `bench/planete/ephemerides.gd`. Planètes : éléments moyens du JPL (Standish, 1800 à 2050, puis précision qui baisse lentement) ; Lune : principaux termes de Meeus ; pôles et rotations : Union astronomique internationale ; comètes : éléments publiés, sans perturbations.
- **Date** : à l'ouverture, celle de l'ordinateur. T : temps réel, 1 heure, 1 jour ou 10 jours par seconde ; « Revenir à maintenant » dans la liste. L'année de 6 minutes du §12 est remplacée par la vraie durée.
- **Rotation** : le repère de la scène reste attaché au corps au premier plan (tuiles, carrés et villes ne bougent pas) ; ce sont le Soleil, les étoiles et les autres corps qui tournent autour. En altitude (plus de 1,3 à 2,4 rayons), la caméra ne suit plus le sol : on voit le corps tourner. Près du sol, on voit le Soleil se déplacer. Jour, nuit et saisons de la Terre sont ceux de la date.
- **Ralenti** : près d'un corps, un tour dure au moins 12 s, pour éviter un clignotement jour/nuit [PI].
- **Limites** : distances toujours resserrées (§12), donc les planètes vues depuis la Terre ne sont pas au bon endroit du ciel ; la direction du Soleil et celle de la Lune sont justes. Io, Europe, Ganymède, Callisto, Titan et Triton suivent des orbites rondes (écart de quelques degrés). Les étoiles du ciel restent inventées. L'éclairage à l'intérieur d'une ville ne change pas.

## 14. Rendu de la Terre vue de l'espace (branche `rendu-terre`, fusionné dans main le 23 déc. 2026 à la demande du propriétaire)

Demande du propriétaire (22 déc. 2026) : « le but final c'est d'avoir ce rendu » (vidéo et image d'un autre jeu, prises comme référence d'ambiance ; aucune de leurs images n'est utilisée), puis « les lumières nocturnes ne devraient être que là où il y a vraiment des villes ». Point de restauration `avant-rendu-terre`.

- **Images** (`textures/planete/`, 4096 × 2048, préparées par `outils/donnees/textures_terre.py`) : jour, lumières et nuages de la NASA (domaine public ; nuages détourés par Tom Patterson), lieux habités Natural Earth (domaine public). Copies prises dans le paquet npm three-globe et le dépôt turban/webgl-earth, les sites de la NASA n'étant pas joignables depuis la machine de travail.
- **De loin** : photo, nuages qui glissent (un tour en 20 jours [PI]) et leur ombre, océan sombre avec reflet du Soleil, crépuscule orangé, nuit noire. **Près du sol** (sous 0,12 à 0,45 rayon, soit 30 à 110 km sur Terre) : couleurs et relief du jeu.
- **Lumières de nuit** : celles des villes fondées, sur tous les corps, selon la population (minimum pour une ville vide, maximum à 100 000 habitants). Interprétation retenue de la demande [PI] : « vraiment des villes » = villes du jeu. Le bouton « Lumières du monde réel » de la liste ajoute celles des vraies villes ; coupé au départ, réglage gardé dans `user://planete.cfg`.
- **Halo d'air** du côté du jour, de la couleur du corps (Mars, Vénus, Titan) ; ciel avec voiles bruns et bleus (inventés).
- **Limites** : la photo et le relief inventé du jeu ne coïncident pas (la couleur change en descendant) ; pas de vraie photo pour les autres corps ; vues depuis un autre corps, les villes fondées sur Terre ne brillent pas ; nuages fixes dans leur forme.

## 15. Vraies cartes de toutes les planètes et lunes (branche `planetes-reelles`, fusionné dans main le 23 déc. 2026 à la demande du propriétaire)

Demande du propriétaire (22 déc. 2026) : « faire pareil pour les autres planètes du système solaire » (vidéos de la Lune, Mars, Mercure, Vénus, prises comme référence d'ambiance), puis « les nuages ne bougent pas et on dirait que les continents ont un problème d'affichage ». Point de restauration `avant-planetes-reelles`.

- **16 corps** ont leur carte (`IMAGES` dans `planete.gd`), de loin comme au premier plan ; vrai relief accentué pour la Lune, Mars, Mercure et Pluton. Sources et licences : `textures/planete/CREDITS.md`.
- **Vu de l'espace, le relief inventé du jeu s'efface** (sphère lisse) ; il revient avec les couleurs du jeu en descendant (0,45 à 0,12 rayon).
- **Saturne** : anneaux aux vrais rayons (C, B, Cassini, A, Encke) et ombre de la planète.
- **Terre, défaut corrigé** : l'ancienne image de nuages avait des aplats gris à bords nets, et la photo montrait le fond des mers ; les deux passaient pour de faux continents. Nuages lisses, océan uni.
- **Nuages animés** à l'horloge de l'écran : un tour en 6 minutes, vents par latitude, formes changeantes [PI]. Bien plus rapide que la réalité, pour que ce soit visible.
- **Ciel** : calcul du bruit sans sinus (cassures vues sur l'écran du propriétaire), grain contre les bandes. À confirmer sur son appareil.
- **Limites** : le sol où l'on bâtit reste inventé et ne suit pas ces cartes ; Vénus montre ses nuages, pas son sol ; Uranus sans détail.

## 16. Sol réel jusqu'à la ville, et terraformation (branche `sol-reel`, fusionné dans main le 23 déc. 2026 à la demande du propriétaire)

Demandes du propriétaire (22 déc. 2026) : « il faut absolument régler ce problème : le sol où l'on bâtit reste celui du jeu », puis « pour les planètes inhabitables j'ajouterais une fonction terraformation ; si la zone ou la planète n'est pas terraformée, elle devra avoir l'aspect sans terraformation ». Point de restauration `avant-sol-reel`. Ceci remplace la limite « le sol reste inventé » du §15.

- **Relief réel** (Terre, Lune, Mars, Mercure, Vénus, Pluton) : altitudes de la vraie carte, réduites (`RELIEF` dans `sol_reel.py`) [PI]. La grande pente de la carte est aménagée à plat dans la ville ; les collines à bâtir viennent d'un relief fin inventé, d'autant plus fort que la vraie région est accidentée.
- **Sans carte d'altitudes mondiale** (Io, Europe, Ganymède, Callisto, Titan, Triton) : couleurs réelles, relief encore inventé. Titan : quatre lacs de méthane placés à la main, contours approximatifs.
- **Couleurs** : la vraie carte reste affichée jusqu'au sol, avec un grain ajouté de près. Vénus et Titan : nuages vus de l'espace, sol radar ou infrarouge dessous.
- **Villes** : sol nu de la couleur du lieu, sans herbe, arbre ni haie, ciel noir étoilé (sans air) ou teinté (avec air), pas de pluie à l'écran. Sur Terre, même règle pour les déserts et les glaciers, avec un ciel normal.
- **Terraformation** (`planete_terra.gd`) : zone de 2,5 carrés de rayon (25 000 €) ou astre entier (500 000 € au niveau 5, doublé à chaque niveau) [PI]. Payée par la ville du carré, sinon par la plus riche de l'astre, à sa prochaine ouverture. Effet immédiat : végétation et ciel bleu.
- **Elle ne change que l'aspect** : ni relief, ni eau, ni règles de simulation. Vivre sur un sol non terraformé n'a pas de conséquence.
- **Villes déjà fondées** : leur terrain ne bouge pas (`sol` absent de la sauvegarde = ancien sol), mais leur décor suit la nouvelle règle.
- **Restes de verdure** : les parcs et les champs que le joueur construit gardent leurs plantes.

## 17. Construire sur les reliefs (branche `relief`, fusionné dans main le 23 déc. 2026 à la demande du propriétaire)

Demande du propriétaire (22 déc.) : construire à tous les niveaux, pas seulement au niveau 0, et pouvoir détruire arbres et décor pour construire. Vaut pour toutes les cartes.

- **Principe** (`bench/relief.gd`) : la ville reste une grille ; chaque case construite reçoit une altitude. Le relief naturel n'est jamais modifié : le sol affiché est recalculé depuis l'état des cases (naturelle, défrichée, terrasse) et leur altitude.
- **Routes** : elles suivent la pente, 3,5 m de dénivelé au plus par case de 12 m [PI] ; au-delà, elles creusent la colline. Carrefours à quatre branches plats. Voitures, bus, secours et piétons suivent la pente.
- **Bâtiments et services** : terrasse au niveau de la rue qui les dessert, mur de soutènement, colline taillée en talus autour.
- **Arbres et rochers** : retirés par la construction, ou par l'outil « Effacer » seul (30 € la case).
- **Prix** : 60 € de terrassement par case de pente pour une route ou un service [PI], compris dans le prix annoncé. Rien de plus pour zoner.
- **Annuler** rend la pente et ses arbres. **Sauvegarde** : clé facultative `relief`, absente si rien n'est bâti sur une pente.
- **Souris et caméra** : la case visée est celle de la pente sous le curseur ; la caméra suit le relief.
- **Limites** : l'eau reste réservée aux ponts ; pas de tunnel ni de viaduc ; un bâtiment étendu garde une seule altitude ; la pente ne change ni la vitesse ni les coûts d'entretien.

## 18. Zoom sans chargement de l'orbite à la ville

Trois étapes : 1. préparer la ville pendant la descente ; 2. raccorder les deux vues (même point de vue, même relief, mêmes couleurs) ; 3. faire de même en remontant. Les trois étapes sont faites et validées par le propriétaire (23 déc. 2026).

### Étape 1 (validée par le propriétaire le 23 déc. 2026)

- **Déroulement** (`bench/planete/descente.gd`) : « Fonder » ou « Entrer » fait descendre la caméra au rythme de la préparation ; au zoom, une ville existante se prépare sous 9 km [PI] et on y entre en arrivant en bas. La planète s'efface en 0,7 s.
- **Deux scènes ensemble** : la partie a besoin de la fenêtre principale ; la planète passe donc dans une vue à part (SubViewport, son propre monde 3D) dont l'image couvre la fenêtre. Le rendu 3D de la ville est coupé jusqu'à l'arrivée.
- **Préparation en tranches** de 6 ms par image [PI] (`_fond`, `_slice`, `_souffler`) : même ordre et même résultat qu'un chargement ordinaire. Fichiers et textures lus par un autre fil. Le rattrapage d'absence se fait avant l'arrivée, étape par étape.
- **Renoncer** (bouton, Échap, zoom arrière) : possible jusqu'à l'arrivée ; rien n'est écrit avant. Les crédits en attente d'une ville sont lus, et retirés de la fiche seulement à l'entrée.
- **Gain annexe** : avec Terrain3D, le maillage de secours, jamais affiché, n'est plus calculé.
- **Mesures** sans écran, bridées à 60 images/s : ville neuve de 128 cases, 6 à 8 s de descente, image la plus longue 65 à 72 ms (1 455 ms avant, à la lecture des fichiers) ; ville de 900 bâtiments et 3 jours d'absence, 9 à 11 s, image la plus longue 154 à 159 ms.
- **Reste** : le chargement s'affiche encore au démarrage du jeu, depuis le menu, et au retour vers la planète la vue change d'un coup. Fluidité et mémoire vidéo à vérifier sur une vraie carte graphique.

### Étape 2 (validée par le propriétaire le 23 déc. 2026)

- **Principe** (`bench/planete/raccord.gd`) : une fois la ville prête, elle est réduite à deux images de 320 × 320 points (hauteur et couleur du sol, routes et bâtiments compris, un point tous les 12 m). Sous 3 500 m [PI], en 1,8 s [PI], la planète prend cette forme et ces couleurs ; l'angle, le champ de vision, le Soleil, la lumière et la brume glissent vers ceux de la ville. La grille et les repères s'effacent.
- **Fondu** : la caméra de la ville est posée exactement où est celle de la planète. Les deux bougent ensemble pendant le fondu, puis la caméra rejoint sa place en 3 s.
- **Carte à l'endroit** : la carte d'une ville était l'image miroir de son carré, sur les six faces. Les villes neuves portent `endroit` dans leur adresse et sont à l'endroit ; les villes d'avant gardent leur terrain (sans `endroit`) et la planète se plie à leur carte pendant le raccord.
- **Décor lointain** des villes de planète, anciennes comprises : c'est désormais le relief réel des alentours, et non des montagnes tirées au sort. Une bande le joint au bord du terrain ; pas de nappe d'eau sur les corps sans liquide.
- **Carrés de biais** près des coins d'une face : la planète se redresse pendant le raccord.
- **Étalonnage** : les deux rendus n'utilisent pas la même courbe de couleurs ; l'écart est compensé par des réglages posés sur captures [PI] (`rac_reglage`). De jour, l'écart moyen mesuré est de l'ordre de 5 à 10 niveaux sur 255 ; il est plus grand à l'aube, au crépuscule et sur la Lune (10 à 20).
- **Mesures** sans écran, 60 images/s : ville neuve 7,6 à 9,7 s, image la plus longue 57 à 78 ms ; ville de 900 bâtiments 10,6 s, 157 ms.
- **Reste** : arbres en volume, bâtiments, vagues et lumières de la ville apparaissent pendant le fondu. Retour vers la planète : étape 3.

### Étape 3 (validée par le propriétaire le 23 déc. 2026)

- **Principe** (`bench/planete/remontee.gd`) : la descente à l'envers. La ville est enregistrée (comme avant, et en cas d'échec on reste en ville), le temps s'arrête, l'interface s'efface et la caméra monte au-dessus du centre. Pendant ce temps la planète s'ouvre, invisible, dans sa vue à part, par tranches de 6 ms. Elle apparaît en 0,7 s avec l'aspect de la ville et la même caméra ; la partie est libérée ; puis la planète reprend sa forme en 1,8 s et la caméra monte à 25 km en 5 s [PI].
- **Deux façons de partir** : pause → « Retour à la planète », ou insister sur le zoom arrière une fois au plus haut (environ 5 crans [PI], un message prévient au premier).
- **Rester en ville** : bouton, Échap ou zoom avant, jusqu'au fondu. La caméra et la vitesse reviennent où elles étaient.
- **Prendre la main** : tout geste pendant la montée de la planète l'arrête et rend les textes. On ne rentre pas aussitôt dans la ville quittée, sauf en zoomant vers elle.
- **Hauteur du relais** : 1 100 m, ou celle du joueur s'il est déjà plus haut ; la caméra ne redescend jamais.
- **Mémoire** : les teintes du sol d'une ville de planète (environ 2 Mo) restent en mémoire pour refaire sa vue de haut au départ.
- **Mesures** sans écran, 60 images/s : montée complète 8 à 11 s (relais au bout de 4 à 6 s) ; image la plus longue 26 à 35 ms, 37 à 59 ms pour 900 bâtiments. Avant, l'ouverture de la planète bloquait 0,3 à 0,7 s.
- **Reste** : si la ville est de jour et son carré de la planète de nuit, la lumière change pendant la montée (deux horloges différentes). Le démarrage du jeu et les villes ouvertes depuis le menu gardent l'écran de chargement. Fluidité et mémoire vidéo à vérifier sur une vraie carte graphique.

### Le joueur conduit le zoom (23 déc. 2026, demande du propriétaire ; à valider)

Demande : « je ne veut pas un zoom automatique c le joueur qui zoom vers la ville ou dezoom vers lorbite ». Ce paragraphe remplace, dans les trois étapes ci-dessus, tout ce qui déplaçait la caméra sans le joueur : la descente au rythme de la préparation, l'arrivée en 3 s, la montée de la ville et les 5 s de montée vers 25 km.

- **Règle** : la caméra ne monte ni ne descend que par la molette, le pavé tactile ou le clavier. Quand le joueur s'arrête, elle s'arrête.
- **Hauteur du passage** (`raccord.gd`, `relais`) : celle où toute la carte de la ville est à l'écran, 1 100 m pour 64 cases, 1 350 m pour 96, 1 800 m pour 128. La même à l'aller et au retour.
- **Vers la ville** : sous 20 km [PI], la ville vers laquelle le joueur zoome se prépare en silence. « Fonder » et « Entrer » lancent la préparation tout de suite ; la caméra ne bouge pas et le bouton du haut dit quand zoomer. Au passage, la planète s'efface en 0,7 s et le même zoom continue dans la ville, à l'endroit et dans la direction que le joueur regardait. Chaque cran rapproche aussi la vue du centre de la ville, juste assez pour l'avoir à l'écran en bas.
- **Ville pas encore prête** : le zoom s'arrête à 1,15 fois la hauteur du passage [PI], et le bouton du haut affiche l'avancement. La préparation va alors plus vite (tranches de 14 ms au lieu de 6, la caméra étant arrêtée). Les fichiers sont lus dès qu'un carré est choisi.
- **Vers l'orbite** : au zoom arrière, à partir de 0,7 fois la hauteur du passage [PI], la planète s'ouvre derrière la ville, qui continue de vivre. Au passage, la ville est enregistrée (en cas d'échec on y reste), puis la planète apparaît sous la même caméra et le même zoom continue. Si la planète n'est pas prête, la caméra peut monter jusqu'à 1,6 fois cette hauteur et un message le dit. Redescendre rend la planète ; redescendre pendant le fondu ramène en ville.
- **Même caméra des deux côtés** : l'inclinaison et le champ de vision ne dépendent plus que de la hauteur, avec la même formule pour la ville et la planète (`inclinaison`, `champ`). Près du sol, la planète se regarde donc avec l'angle de la ville, plus plongeant qu'avant. La planète prend l'aspect de la ville selon la hauteur ; la durée (0,8 s au moins [PI]) ne compte que si la ville est prête après l'arrivée du joueur.
- **Bouton « Retour à la planète »** (pause) : ce n'est pas un zoom. La planète apparaît en fondu, directement sur la vue habituelle du carré (25 km), sans voyage. « Rester en ville » et Échap l'annulent jusqu'au fondu.
- **Pavé tactile** : les fractions de cran comptent pour leur part, dans la ville comme sur la planète.
- **Vignette** : l'enregistrement d'une ville de planète n'écrit plus d'image d'aperçu, que rien n'affichait.
- **Touches** : + et − (ou Pg↑ et Pg↓) zooment sur la planète comme dans la ville ; tenues, elles passent de l'une à l'autre.
- **Brume** : dans une ville de planète, elle s'amincit au-dessus de 900 m, pour que le sol reste visible pendant le passage.
- **Décor autour de la carte** : il prend la couleur de la planète à cet endroit. Il était 3 à 5 fois plus clair que le sol de la ville (mesuré), ce qui dessinait un carré sombre vu de haut.

**Accès depuis le nouvel écran d'accueil** (branche `interface`, 23 déc. 2026, à valider) : les anciens boutons « Système solaire » et « Planète » du menu principal n'existent plus. On passe par « Nouvelle partie » (Système solaire ou Système aléatoire, puis difficulté), qui ouvre la vue d'ensemble. Le carré du décor de l'accueil est une ville en lecture seule, livrée avec le jeu. Voir `11_INTERFACE.md`.

### Zoom rapide (23 déc. 2026, demande du propriétaire ; à valider)

Demande : « oui raccourcis le chargement du zoom et du dézoom ». Trois changements, sans effet sur la simulation ni sur le dessin du sol.

- **Autres cœurs du processeur** (`bench/fils.gd`) : le sol de la ville, sa vue de haut et les tuiles de la planète se calculent sur les autres cœurs. Le jeu lui-même n'y passe plus que 0,04 s au lieu de 1,8 s pour le sol d'une carte de 128 cases. Seules des données qui ne changent pas y sont lues. Les bâtiments se dessinent par durée et non plus par nombre, et les tranches s'allongent quand l'image a du temps libre.
- **Gardé en mémoire** : la planète pendant la visite d'une ville, et la dernière ville quittée pendant le survol. Jamais plus d'une planète et d'une ville. Rien n'est gardé au-delà de 2 200 Mo de mémoire vidéo ou sous 1 000 Mo de mémoire vive libre [PI] (`raccord.gd`, `place_en_memoire`).
- **Quand la ville gardée n'est pas reprise** : autre ville, fichier changé (heure et empreinte du contenu), sol terraformé entre-temps. Elle est alors relue. La ville reprise rattrape l'absence et reçoit les versements des autres villes, comme au chargement.
- **Préparation dès 60 km** (`descente.gd`, `seuil`) au lieu de 20 km [PI] ; 90 % du rayon sur un petit astre, 20 km au moins. Seulement si le joueur zoome vers le sol. Rien ne change à l'écran avant 20 km, et la vue n'est pas attirée. Un terrain vide choisi, « Fonder », une autre ville, une route ou une terraformation passent avant.
- **Demi-tour** : au-dessus de 25 km les textes reviennent et la ville reste prête ; au-dessus de 1,25 fois la hauteur de préparation, elle est rendue ou gardée en mémoire.

Mesures sans écran, 60 images/s, 4 cœurs, ville de 900 bâtiments sur la planète 5151, zoom rapide de 60 km au sol en 1,2 s :

| | Avant | Après |
|---|---|---|
| Descente, première visite : attente au-dessus de la ville | 5,0 s | 2,1 s |
| Descente, retour dans la même ville : attente | 5,0 à 5,4 s | 0,6 s |
| Montée, première fois | 3,5 s | 3,2 s |
| Montée, fois suivantes | 3,1 à 3,2 s | 1,4 à 1,5 s |
| Image la plus longue, descente | 108 à 119 ms | 68 à 117 ms |

Avec un zoom plus lent, la préparation se fait pendant la descente et l'attente diminue d'autant.

- **Mémoire** : huit allers-retours de suite, 271 à 272 Mo, nombre d'objets stable.
- **Contrôle du sol** : empreinte de dix cartes (villes en pente comprises) identique à la version d'avant, ligne à ligne.
- **Reste** : la première montée ne gagne presque rien. Fluidité et mémoire vidéo à vérifier sur une vraie carte graphique. Le mode de secours OpenGL n'accepte que 256 tuiles de planète à la fois ; au-delà il l'écrit dans le journal, avant comme après ce travail (Vulkan n'est pas concerné). Idée non faite : garder le sol de chaque ville sur le disque.
