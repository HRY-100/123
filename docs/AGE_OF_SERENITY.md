# Age Of Serenity — ce qui change par rapport à CITÉ

Age Of Serenity est la version stratégie en temps réel de CITÉ. Elle part de CITÉ (écran « Cadran ») et garde sa ville : même zonage, mêmes habitants, mêmes services. [PI] = valeur proposée, à régler.

## 1. Catégorie « Défense » (23 décembre 2026, à valider)

Demande du propriétaire : garder le zonage, ajouter une seule catégorie de bâtiments, la défense. Douzième outil du
Cadran, touche **B**. Un bâtiment militaire se pose au bord d'une route, comme un service.

| Bâtiment | Type | Terrain | Prix [PI] | Entretien par mois [PI] | Personnel sans diplôme / qualifié / très qualifié [PI] | Disponible dès [PI] |
|---|---|---|---|---|---|---|
| Tour de guet | 34 | 1 × 1 | 1 500 € | 60 € | 3 / 0 / 0 | Hameau |
| Caserne | 33 | 2 × 2 | 6 000 € | 300 € | 20 / 4 / 1 | Village |
| Terrain d'exercice | 35 | 3 × 2 | 2 500 € | 100 € | 2 / 3 / 0 | Village |
| Arsenal | 36 | 2 × 2 | 8 000 € | 250 € | 4 / 6 / 1 | Bourg |
| Fort | 37 | 3 × 3 | 20 000 € | 500 € | 16 / 4 / 1 | Bourg |
| Poste radar | 38 | 1 × 1 | 5 000 € | 200 € | 0 / 3 / 1 | Ville |
| Base aérienne | 39 | 4 × 3 | 45 000 € | 1 200 € | 8 / 12 / 5 | Grande ville |

- Chantier, tranches de paiement, entretien, fiche, démolition et sauvegarde : les règles des services, inchangées.
- Le personnel est recruté parmi les habitants. Un seul budget, « Défense », règle les sept types (Gestion › Budget).
- Recherche de Gestion : « Construire : Caserne », et ainsi de suite pour les bâtiments disponibles.
- Les noms viennent des fiches civ-1. Ces fiches ne donnent ni prix, ni durée, ni points de vie.
- Données : `bench/city_data.gd` (`SVC`, `DEFENSE`, `POSES`, `SVC_UNLOCK`, `B_DEF`), `bench/institutions.gd` (`NEED`).
  Dessin : `bench/defense.gd`. Essai : `outils/tests/test_defense.gd`.

**Pas encore là** : unités, combat, points de vie, adversaires, portée des tours. Un bâtiment militaire occupe du
terrain, coûte de l'argent et emploie des habitants ; il ne protège de rien. Cela vaut pour la ville de CITÉ : dans le camp et la ville des Âges I à VI, l'armée est aux parties 17, 20, 26 et 33.

## 2. Nom du projet et sauvegardes

Le projet s'appelle « Age Of Serenity » : ses parties sont dans leur propre dossier
(`%APPDATA%\Godot\app_userdata\Age Of Serenity`). Les villes de CITÉ n'y apparaissent pas et ne risquent rien : CITÉ ne
connaît pas les types 33 à 39, une ville qui en contient ne doit donc pas lui être donnée.

## 3. Zoom rapide (23 décembre 2026, à valider)

Le passage entre l'orbite et la ville charge moins longtemps : calculs sur les autres cœurs, planète et dernière ville
gardées en mémoire, préparation dès 60 km d'altitude. Même travail dans CITÉ. Mesures et règles : fin du §18 de
`CITE_SIMULATION_SOCIETALE/10_PLANETE_ZOOM_CONTINU.md`. Essais : `outils/tests/test_memoire.gd` et `test_approche.gd`.

## 4. Modèles 3D par âge (23 décembre 2026, lot d'essai, à valider)

Onze installations de l'Âge I et le même logement aux douze âges, fabriqués par `outils/blender/ages/`. Règles de
cohérence, images et reste à faire : `docs/CHARTE_VISUELLE.md`.

Ces modèles d'essai ne sont pas dans le jeu. Ceux des Âges I à VI, dans `modeles/`, ont été refaits un à un.

## 5. Passage d'un âge à l'autre (23 décembre 2026, proposition à valider)

Conditions des onze passages et rôle de l'Âge XII : `docs/PASSAGE_DES_AGES.md`. Arbre de l'Âge I fourni par le propriétaire : `docs/ARBRE_AGE_01.md`. Arbre complet des douze âges : `docs/ARBRE_DES_AGES.md` (produit par `outils/arbres/generer.py`). Programmés : l'Âge I (parties 8 et 9), l'entrée dans l'Âge II (partie 14) et l'Âge II lui-même (partie 15). **Pas encore là** : les autres passages.

## 6. Zonage par âge (validé par le propriétaire le 24 décembre 2026)

Les zones s'ouvrent une par une : agricole et résidentielle (Âge III), commerciale (IV), industrielle (V), bureaux (VI). Chacune a un
monument unique qui se transforme à chaque âge et donne un pouvoir au joueur. Détail : `docs/ARBRE_DES_AGES.md`, partie 4.
À partir de l'Âge VI, les civils sont autonomes et le joueur dirige six équipes, automatiques par défaut : pompiers, police, hôpital,
éboueurs, militaires, ouvriers des travaux publics.
« S'installer » : le joueur sélectionne des travailleurs, puis clic droit sur une zone ; ils y bâtissent leur maison et deviennent des
habitants autonomes. À chaque passage d'âge, la ville se transforme rue par rue en partant des monuments, et les métiers changent avec elle.
Le marché est le cœur de la ville : il nourrit les habitants, verse au joueur 10, 20 ou 30 % de ce que produisent les zones, et gagne une
fonction à chaque âge (commandes, contrats, exposition universelle…). Un contrat remplace un gisement absent de la carte.
Trois bâtiments s'ajoutent à l'Âge VI : commissariat, caserne de pompiers, décharge.
Programmé pour l'Âge III : zones agricole et résidentielle, « S'installer », la part du marché, les deux premiers pouvoirs (partie 21).
Programmées pour l'Âge IV : la transformation rue par rue (partie 22) et la zone commerciale (partie 27). Pour l'Âge V : la zone industrielle (partie 34), les contrats de la Bourse (partie 35) et les paysans en trop (partie 36). Pour l'Âge VI : la zone de bureaux, les rayons du Grand magasin et votre part en pièces (partie 41), les équipes dirigées (partie 42). **Pas encore là** : tout ce qui vient après. Le zonage de la ville de CITÉ est inchangé.

## 7. Quatre ressources, du début à la fin (validé par le propriétaire le 24 décembre 2026)

Nourriture, énergie, matériaux, argent : quatre compteurs qui changent de forme avec l'âge (bois → charbon → pétrole → électricité, par exemple).
Un âge se paie avec ce que l'âge d'avant produisait. Une évolution sautée peut toujours être rattrapée. Aucun passage ne demande d'adversaire.
Détail : `docs/ARBRE_DES_AGES.md`, parties 1 à 3. Le camp et le village ont déjà ces quatre compteurs et les dépenses (parties 8, 9, 14 et 15) ; l'or, première forme de l'argent, arrive à l'Âge II, les pièces à l'Âge III, le fer remplace la pierre à l'Âge V (partie 32), l'acier le fer à l'Âge VI, où le charbon et le pétrole donnent l'énergie (partie 39). **Pas encore là** : les changements de forme suivants, à partir de l'Âge VII.

## 8. Âge I, première étape : le camp (24 décembre 2026, envoyé sur GitHub, à valider)

Quatre hommes, quatre femmes, une carte sauvage avec une rivière ; ni champ, ni bétail, ni maison. Depuis le 27 décembre, on y arrive par
« Nouvelle partie » et le choix d'un endroit sur une planète, et la grande tente est à bâtir : voir § 23. Chaque personne se dirige comme dans Age of Empires.

Les images de cette partie et de la suivante datent d'avant le Cadran (voir § 12).

![Le camp](ages/camp_jour.jpg)
![Trois personnes abattent un arbre](ages/camp_hache.jpg)
![La nuit](ages/camp_nuit.jpg)

| Geste | Effet |
|---|---|
| Clic gauche ; glisser ; double-clic ou Ctrl + clic | Une personne ; celles du rectangle ; toutes celles de l'image |
| Maj + clic | Ajouter ou retirer une personne |
| Clic droit | Aller là, récolter, chasser, pêcher ou rapporter, selon ce qui est visé |
| Maj + clic droit | Ajouter l'ordre à la suite |
| Ctrl + chiffre ; chiffre ; deux fois ; Maj + chiffre | Former un groupe ; le rappeler ; aller le voir ; l'ajouter |
| X ; R ; H ; Espace ; touche « : » | S'arrêter ; rapporter ; grande tente ; voir le choix ; personne sans ouvrage |
| Bords de l'image, flèches, ZQSD ; molette ; A et E | Déplacer ; approcher ; tourner |
| P ; F1, F2, F3 ; F10 | Arrêter le temps (les ordres restent possibles) ; ×1, ×2, ×4 ; menu |

Règles de l'arbre appliquées : la grande tente loge 8 personnes et reçoit toutes les récoltes ; environ 20 unités par personne et par
minute quand la ressource est à 30 m ; nourriture (viande, poisson, baies), énergie (bois), matériaux (pierre), pas d'argent.

| Valeur [PI] | |
|---|---|
| Marche ; charge ; récolte | 3 m/s ; 10 unités ; 1 par seconde |
| Contenu | arbre 60, buisson 125, pierre 250, banc de poissons 200, cerf 100 |
| Chasse | lance à 10 m, une toutes les 1,7 s ; 3 coups ; le troupeau fuit |
| Épuisement | la personne cherche la même ressource à moins de 45 m, sinon elle rapporte et attend |

- Comme dans Age of Empires, passer du bois à la pierre fait perdre le bois porté ; viande, poisson et baies se remplacent.
- Chaque départ a du bois, des baies, de la pierre et un troupeau à moins de 50 m, du poisson à une soixantaine de mètres (vérifié sur
  quinze cartes).
- Une personne cachée par un arbre reste visible en ocre ; un arbre collé à la caméra s'efface.
- Enregistrement chaque jour du jeu et en quittant. Depuis le 27 décembre, un fichier par camp, avec sa planète (§ 23).
- Fichiers : `bench/ages/` (monde, gens, commandes, dessin, corps, hud, fenetres, camp, sauvegarde, attente), modèles
  `modeles/age_01/` faits par `outils/blender/ages/camp_jeu.py`. Essai : `outils/tests/test_camp.gd`.

**Pas encore là** : naissances, dangers, brouillard de guerre, sons. Les combats sont venus ensuite (partie 17). Les
rives gardent les angles de la carte de CITÉ. La fluidité n'a pas été mesurée sur le PC du propriétaire.

## 9. Âge I, deuxième étape : évolutions et bâtiments (24 décembre 2026, à valider)

Le camp part toujours de huit personnes et d'une tente ; il devient un village. Les 19 évolutions et les 12 bâtiments ont les noms, les
lieux, les demandes, les tailles et les effets de `docs/ARBRE_DES_AGES.md` : le test compare le jeu et le document.

![Le village](ages/age1_village.jpg)
![Ferme, enclos et prairie](ages/age1_elevage.jpg)
![La fenêtre de l'arbre](ages/age1_arbre.jpg)

| Geste | Effet |
|---|---|
| « Bâtir » sur le Cadran, ou B et une lettre | Choisir un bâtiment à poser |
| Clic gauche ; Maj + clic | Poser et y envoyer les personnes ; en poser plusieurs à la suite |
| Clic droit ou Échap | Renoncer. Fantôme rouge : la raison est écrite |
| Clic droit sur un chantier, un champ ou la ferme | Bâtir, cultiver, élever |
| Clic droit sur une chèvre ; Ctrl + clic droit | La capturer vivante ; la chasser |
| Un bâtiment choisi, puis « Rechercher » | Lancer une recherche ou faire venir une personne ; cliquer dans l'attente l'annule et rend tout |
| La tente choisie, clic droit | Lieu où vont les nouvelles personnes (sur un arbre : elles coupent du bois) |
| Suppr | Démolir ; un chantier rend ce qui n'est pas bâti |
| T | Arbre de l'Âge I et passage à l'Âge II (partie 14) |

**Élevage** : on capture des chèvres à la corde ou au piège ; elles s'apprivoisent dans l'enclos, passent à la ferme, donnent du lait et des
petits. **Agriculture** : une parcelle se prépare, pousse, se récolte, puis recommence ; elle rend deux fois plus en terre fertile. Une seule
des deux voies suffit pour l'Âge II.

| Valeur [PI], à essayer | |
|---|---|
| Recherche petite, moyenne, grande | 50, 100, 200 de nourriture et autant de bois ; 1, 2, 4 minutes |
| Nouvelle personne ★ | 50 nourriture, 25 s, s'il reste un logement ; 60 personnes au plus |
| Réserve de nourriture ★ | 600, doublée par un grenier |
| Bâtiments | 50 à 160 bois, 0 à 60 pierre, 25 à 75 s pour une personne |
| Piège ★ | 15 bois ; retient la chèvre qui passe |
| Enclos ; ferme ; apprivoiser | 8 bêtes ; 20 bêtes ; 2 jours du jeu, 1 avec Apprivoisement |
| Lait ; fourrage ; naissance | 4 par bête et par minute ; 1 à rendre ; 1 par couple toutes les 8 minutes |
| Parcelle | 20 s de préparation, 40 s de pousse, 40 de grain |
| Terrain | 0,4 m de pente au plus |

★ : ajouts faits pour que l'âge soit jouable, absents de l'arbre validé.

- Un joueur simple, joué par le programme sans rien recevoir, remplit les conditions de l'Âge II en 12 à 15 minutes sur trois cartes, par la voie
  agricole (12,5 et 12,7 min) ou pastorale (14,7 et 14,9 min).
- Un camp enregistré avec la version précédente se rouvre à l'identique ; il reçoit les chèvres et les terres fertiles.
- Entre des bâtiments serrés peuvent rester des coins fermés : personne n'y est envoyé, et qui s'y trouve en sort.
- Fichiers : `bench/ages/age1.gd` (données), `village.gd` (règles), `ordres.gd` (ordres du Cadran), `arbre.gd` (fenêtre). Essai :
  `outils/tests/test_age1.gd`, en cinq parties (donnees, gestes, regles, elevage, sauver).

**Pas encore là** : le combat (l'archer se forme à l'Âge II, partie 17 ;
à l'Âge I, « Arc » ne sert qu'à la chasse), naissances de personnes, dangers, sons. Les modèles sont ceux du lot d'essai, pas encore les versions ultra réalistes. La fluidité
n'a pas été mesurée sur le PC du propriétaire.

## 10. Musiques (24 décembre 2026, à valider)

Dix-neuf morceaux fournis par le propriétaire, 48 minutes, 39 Mo dans `musiques/`. Tous sont ramenés au même volume (−18 LUFS) et leurs
silences de début et de fin sont coupés.

| Écran | Morceaux |
|---|---|
| Accueil | 2, l'un après l'autre |
| Âge I | les 2 morceaux « tout âge » : les fichiers reçus n'en ont pas pour la Préhistoire |
| Âges II à XII | 1 ou 2 par âge, puis un morceau « tout âge » entre eux |

- Un fondu de 3 secondes entre deux morceaux et d'un écran à l'autre ; la musique continue pendant la pause et les chargements.
- Volume : Paramètres › Son. Fichier : `bench/ui/musique.gd`. Essai : `outils/tests/test_musique.gd`.
- **À fournir avant toute diffusion** : l'auteur et la licence de chaque morceau. Les fichiers reçus ne les indiquent pas ; les Crédits du jeu ne les
  citent donc pas encore.

## 11. Un thème par âge, et l'accueil (24 décembre 2026, à valider)

Demande du propriétaire : le menu principal prend le visuel de l'âge, l'écran de jeu la disposition « Cadran », la Gestion la disposition
« Carte vivante », chaque fois avec le thème de l'âge en cours. Couleurs et polices : `docs/CHARTE_VISUELLE.md`, § 6.

![Accueil de l'Âge I](ages/accueil_01.jpg)
![Accueil de l'Âge IX](ages/accueil_09.jpg)

- L'accueil montre l'âge de la partie que « Continuer » reprend ; sans partie, la Préhistoire. Le camp est à l'Âge I, la ville de CITÉ à
  l'Âge IX [PI].
- Décors faits : I (grotte, mains peintes, mammouths sous la neige), II (mur de brique crue, menu écrit sur une tablette d'argile, ville au bord
  du fleuve) et IX (ville de nuit). Ceux des Âges III et IV sont venus depuis (parties 18 et 22). Les sept autres se feront avec leur âge.
- L'ancien film Lune, Terre, quartier a été retiré du projet le 24 décembre 2026, avec l'accord du propriétaire (point de restauration local
  `avant-retrait-film`).

## 12. Le Cadran dans le camp (24 décembre 2026, à valider)

![Le camp et le Cadran](ages/cadran_camp.jpg)

- Disque de pierre en bas : Choisir, Bâtir, Rechercher, Rapporter, S'arrêter, Démolir. « Bâtir » et « Rechercher » ouvrent leurs options sur une
  orbite, avec leur prix ; ce qui est impossible est estompé et dit pourquoi.
- Réserves et personnes en haut, fiche de ce qui est choisi à gauche, petite carte à droite.
- Les gestes et les touches des § 8 et 9 ne changent pas. Une nouvelle touche : **G**, Gestion.

## 13. Gestion « Carte vivante » (24 décembre 2026, à valider)

Le même écran pour le camp et pour la ville. À gauche les informations ; au milieu le plan, qu'elles colorent ; à droite l'explication et les boutons
pour agir ; en bas une frise à tirer pour revoir un autre jour. Détail de la ville : `CITE_SIMULATION_SOCIETALE/11_INTERFACE.md`, § 8.

![Gestion du camp](ages/gestion_camp.jpg)
![Gestion de la ville](ages/gestion_ville.jpg)

| Au camp | |
|---|---|
| Sur le plan | sans ouvrage, places pour dormir, nourriture, bois, pierre, chemin du dépôt, bêtes, champs |
| Sans lieu | évolutions (sur 19), conditions de l'Âge II (sur 4) |
| Clic sur un lieu, puis sur un bâtiment ou une personne | ses chiffres, son état, ses recherches |
| Boutons | choisir les personnes sans ouvrage, bâtir, rechercher, faire venir une personne |

| Valeur [PI] | |
|---|---|
| Lieu | carré de 60 m, nommé par sa direction : « Nord, 60 m » |
| Sans ouvrage | à surveiller dès 1 personne, mauvais au-delà de 2 |
| Chemin du dépôt | bon jusqu'à 30 m, mauvais au-delà de 45 m |
| Jours à revoir | 120, au camp comme en ville |

- Au camp, le temps continue pendant que Gestion est ouverte ; la pause et les vitesses y sont.
- Un jour revu montre les bâtiments encore debout aujourd'hui ; ceux qui ont été démolis n'y sont pas.
- Un camp enregistré avant cette version se rouvre ; son suivi commence ce jour-là.
- Fichiers : `bench/gestion/vivante.gd` (écran commun), `carte_ville.gd` et `bench/ages/gestion_camp.gd` (ce que chacun montre). Essais :
  `outils/tests/test_vivante.gd`, `outils/tests/test_gestion_camp.gd`.

## 14. Le passage à l'Âge II (validé par le propriétaire le 24 décembre 2026)

Le camp devient un village du Néolithique. C'est l'entrée dans l'âge ; la suite est en partie 15.

![L'annonce](ages/age2_annonce.jpg)
![Ce qui a changé](ages/age2_fenetre.jpg)
![Le village](ages/age2_village.jpg)
![Le champ](ages/age2_champ.jpg)
![L'accueil de l'Âge II](ages/accueil_02.jpg)

| Règle | |
|---|---|
| Où | La grande tente choisie, « Rechercher », « Passer à l'Âge II » ; ou la fenêtre de l'arbre (T) |
| Conditions | celles de `docs/ARBRE_DES_AGES.md`, dont une seule voie : les champs ou l'élevage |
| Prix | 400 nourriture et 400 bois |
| Durée | 3 jours du jeu, soit 6 minutes ; 4 min 30 avec Transmission des savoirs |
| Une condition se perd en route | la recherche attend et dit ce qui manque ; rien n'est perdu |
| Annuler | rend tout le prix |

| Ce qui change | |
|---|---|
| Grande tente communautaire | devient la maison communautaire, au même endroit |
| Voie des champs | donne Agriculture : les parcelles deviennent des champs, deux fois plus de grain |
| Voie de l'élevage | donne Domestication animale : la ferme devient un enclos d'élevage, deux fois plus de nourriture par bête [PI] |
| Les deux voies | donnent les deux |
| Les personnes | chacune est remplacée par un descendant, à la même place et au même travail ; sa fiche dit de qui il descend. Prénoms [PI] |
| Réserves, autres bâtiments, évolutions, bêtes | ne changent pas |

- À l'écran : l'image se couvre, la date court de 12 000 à 8 000 av. J.-C., l'âge s'annonce, puis une fenêtre dit ce qui a changé. Le temps du jeu
  est arrêté ; un clic ou une touche abrège ; avec les animations réduites, seule l'annonce reste.
- Couleurs, polices, musique, Gestion et écran d'accueil passent à l'Âge II. « Continuer » reprend « le village de l'Âge II ».
- Une partie enregistrée avant cette version se rouvre à l'Âge I, sans rien perdre. Une partie de l'Âge II ne s'ouvre pas dans une version plus
  ancienne du jeu.
- Fichiers : `bench/ages/age2.gd` (données), `village.gd` (règles), `passage.gd` (annonce), `bench/accueil/ages/decor_02.gd` (accueil), modèles
  `modeles/age_02/` faits par `outils/blender/ages/camp_jeu.py -- --age 2`. Essai : `outils/tests/test_age2.gd`, en cinq parties (texte,
  recherche, voies, ecran, garder).

La voie de l'Âge I qui n'a pas été suivie reste ouverte à la recherche, comme son évolution de l'Âge II.

## 15. La suite de l'Âge II (24 décembre 2026, à valider)

Les douze autres évolutions et les neuf autres bâtiments : l'Âge II de `docs/ARBRE_DES_AGES.md` est complet avec les combats, partie 17.

![Le village](ages/age2_batiments.jpg)
![Bâtir](ages/age2_batir.jpg)
![L'atelier de poterie](ages/age2_poterie.jpg)
![Le bateau de pêche](ages/age2_bateau.jpg)
![Les chariots](ages/age2_chariots.jpg)
![La palissade](ages/age2_palissade.jpg)

| Évolution | Ce qu'elle change dans le jeu |
|---|---|
| Techniques de stockage | réserve de nourriture : 1 800 au lieu de 600, 3 600 avec un grenier |
| Brique crue | 15 personnes par maison au lieu de 10, et la maison change d'aspect ; ouvre la poterie |
| Irrigation | ouvre le point d'eau : récolte + 50 % à moins de 25 m [PI] |
| Marques administratives | ouvre le stockage protégé, dépôt de toutes les récoltes |
| Poterie | deux fois plus de grain porté ; ouvre l'échange des poteries |
| Tissage | 35 points de vie au lieu de 25 ; ouvre l'échange des tissus |
| Cuivre | bois et pierre récoltés + 50 % |
| Comptabilité | deux recherches à la fois à la maison communautaire |
| Menuiserie | ouvre le bateau de pêche |
| Animaux de trait | ouvre le chariot |
| Défense villageoise | ouvre la palissade |
| Pointes de cuivre | à la chasse, une bête tombe en deux coups au lieu de trois |

| Nouveauté | Comment s'en servir |
|---|---|
| Bâtir | deux pages, « Village » et « Nourriture » ; la dernière case passe de l'une à l'autre. La maison y remplace l'abri et la hutte, qui restent debout |
| Poterie, tissage | clic droit sur l'atelier : jusqu'à deux personnes y fabriquent. Une poterie prend 2 bois, un tissu la laine des bêtes d'élevage [PI] |
| Échanges | dix poteries contre 100 nourriture, bois ou pierre, ou 20 or ; dix tissus contre 120, ou 24 or [PI] |
| Bateau de pêche | 100 bois à la menuiserie, deux par camp de pêche ; qui va pêcher le prend et rapporte trois fois plus. Six bancs plus gros, au large, ne se pêchent qu'en bateau [PI] |
| Chariot | 80 bois, 20 pierre et une bête d'un enclos ; clic droit sur la menuiserie pour le prendre ou le rendre. On porte cinq charges [PI] |
| Palissade | presser, tirer, relâcher : la ligne montre son prix et, en rouge, ce qui n'a pas de place. 5 bois tous les 2 m, 4 avec l'évolution qui rend les bâtiments moins chers ; une porte s'ouvre au milieu dès cinq longueurs [PI] |
| Habitants | 120 au plus, au lieu de 60 [PI] |

- L'or a son compteur en haut de l'écran dès l'Âge II. Rien ne s'achète encore avec : il servira aux âges suivants.
- La fenêtre de l'arbre (T) montre les deux âges ; la Gestion compte les évolutions sur 33, les poteries et les tissus.
- Une partie enregistrée avant cette version se rouvre sans rien perdre. Une partie de cette version ne s'ouvre pas dans une version plus ancienne.
- Fichiers : `bench/ages/age2.gd` (données), `village.gd`, `gens.gd` et `monde.gd` (règles), `ordres.gd` (menu), `commandes.gd` (palissade),
  `dessin.gd` ; modèles par `outils/blender/ages/age02_village.py`. Essai : `outils/tests/test_village.gd`, en huit parties (donnees, effets,
  ateliers, bateaux, chariots, palissade, menus, sauver).

**Pas encore là** : les personnes que vous dirigez ne mangent pas ; les habitants des zones, si, depuis l'Âge III (partie 21). L'eau va seule du point d'eau aux champs, personne ne la porte. Le passage à
l'Âge III est en partie 18. La fluidité n'a pas été mesurée sur le PC du propriétaire.

## 16. Pas de route, pas de service (demandé par le propriétaire le 24 décembre 2026, validé le 26 avec tous ses choix)

Dès l'Âge I, tout bâtiment qu'aucune route ne relie à la grande tente est inactif. La règle vaut pour tous les âges de `docs/ARBRE_DES_AGES.md`.

![Quatre bâtiments inactifs](ages/routes_inactifs.jpg)
![Tracer une route](ages/routes_trace.jpg)
![Les mêmes, en service](ages/routes_relies.jpg)
![Un village et ses routes](ages/routes_village.jpg)

| Un bâtiment inactif | |
|---|---|
| Habitation | ne loge personne ; ceux qui y logeaient restent, mais personne d'autre ne peut venir |
| Dépôt | ne reçoit rien : on rapporte au dépôt en service le plus proche |
| Atelier, champ, élevage, piège, point d'eau, grenier, camp de pêche | s'arrête ; personne n'y travaille, rien n'y pousse, aucune bête ne s'y apprivoise |
| Recherche en cours | attend une route, puis reprend où elle en était |
| Ce qui le demande | reste verrouillé, avec « à relier par une route » |
| Passage à l'Âge II | il ne compte pas |

| Geste | Effet |
|---|---|
| Outil « Route » du Cadran, ou C | tracer ou effacer ; personne n'a besoin d'être choisi |
| Presser, tirer, relâcher | la route contourne les arbres, l'eau et les bâtiments ; terminée sur un bâtiment, elle le touche. La longueur, le prix et les bâtiments reliés s'affichent avant de relâcher |
| Effacer une route, puis presser, tirer, relâcher | les routes sous le trait disparaissent ; les bâtiments qui s'arrêteront sont nommés avant |
| Échap ; clic droit | abandonner le trait ; reposer l'outil |

- Un bâtiment inactif porte une route barrée au-dessus de lui ; il est rouge sur la petite carte et dans la Gestion, et sa fiche dit quoi faire.
- Une route compte si on peut la suivre jusqu'à la grande tente. Un bout isolé ne sert à rien : on le dit en le traçant, et la fiche du bâtiment dit
  « sa route ne mène pas à la grande tente ». Couper une route au milieu arrête tout ce qui est au bout ; la raccorder le remet en service.
- Un bâtiment que l'on va poser est orange si aucune route venue de la grande tente ne touche l'endroit : on peut quand même le bâtir, puis tracer.
- On ne bâtit pas sur une route, on marche dessus. Une palissade y ouvre une porte.
- Une partie commencée avant les routes se rouvre avec une route jusqu'à chaque bâtiment ; une partie où un bout isolé suffisait encore le voit
  prolongé jusqu'à la grande tente : rien ne s'y arrête, rien n'est payé. Une partie de cette version ne s'ouvre pas dans une version plus ancienne.

Décidé par le propriétaire le 26 décembre 2026 :

| Choix | |
|---|---|
| Prix à l'Âge I | gratuit |
| Prix à l'Âge II | 1 pierre tous les 2 m, prise aussitôt ; s'il en manque, rien n'est tracé. Une route déjà là reste acquise ; l'effacer ne rend rien |
| Prix à l'Âge III | 2 pierres tous les 2 m, une fois les routes pavées par l'Ingénierie civile (partie 19) |
| Durée | une route se fait aussitôt |
| Au premier jour | un bout de route de 8 m part de la grande tente ; son dernier morceau ne s'efface pas |
| Palissade | elle n'a pas besoin de route |
| Lien avec la grande tente | obligatoire, sauf pour la palissade |
| Vitesse | on ne marche pas plus vite sur la route |

L'Âge III disait « Ouvre routes et ponts » pour l'Ingénierie civile. Les routes existant dès l'Âge I, elle pave maintenant les routes et ouvre
les ponts ; son gain ne change pas.

- Fichiers : `bench/ages/routes.gd` (règle et tracé), `dessin_routes.gd` (terre tassée au sol), `village.gd` (ce qui est en service), `gens.gd`,
  `commandes.gd`, `ordres.gd`, `hud.gd`. Essai : `outils/tests/test_route.gd`, en quatre parties (inactif, trace, neolithique, reprise).

**Pas encore là** : des routes bâties par les personnes. Les routes pavées et les ponts sont venus avec l'Âge III (partie 19). La fluidité n'a pas été mesurée sur le PC du propriétaire.

## 17. Les combats de l'Âge II (validés par le propriétaire le 26 décembre 2026, avec tous leurs nombres)

Des pillards viennent prendre les réserves du village. On forme des combattants à la maison communautaire, on les dirige comme dans Age of
Empires, et la palissade sert enfin.

![Un raid, vu de près](ages/combat_melee.jpg)
![Former des combattants](ages/combat_former.jpg)
![L'alerte et la petite carte](ages/combat_alerte.jpg)
![Les armes et les gestes](ages/combat_gestes.jpg)

| Combattant | Ouvert par | Prix | Points de vie | Coups | Portée |
|---|---|---|---|---|---|
| Défenseur (lance et bouclier) | Défense villageoise | 60 nourriture, 20 bois | 45 | 5 toutes les 1,2 s | au contact |
| Frondeur | Défense villageoise | 40 nourriture, 20 pierre | 30 | 4 toutes les 1,8 s | 10 m, 20 m avec les Armes de jet |
| Archer | Arc (Âge I) | 40 nourriture, 30 bois | 28 | 4 toutes les 1,5 s | 26 m |
| Habitant sans arme, sur ordre seulement | | | 25 | 2 toutes les 1,5 s | au contact |
| Pillard | | | 25 | 3 toutes les 1,4 s | au contact |

Il faut 20 secondes et une place pour dormir par combattant. Le Tissage ajoute 40 % de points de vie, les Pointes de cuivre 50 % de dégâts.

| Raid | |
|---|---|
| Le premier | quatre jours après le passage à l'Âge II ; la fenêtre du passage le dit |
| Les suivants | trois jours après la fin du précédent |
| Combien | trois pillards, puis un de plus à chaque raid ; jamais plus d'un pour cinq personnes (sauf les trois premiers), ni plus de quinze |
| D'où | à 160 m environ, tous du même côté : une minute de marche |
| Ce qu'ils veulent | 20 unités chacun, au dépôt le plus proche : nourriture, puis bois, puis pierre |
| Qui ils frappent | ceux qui les combattent, jamais ceux qui travaillent |
| Quand ils fuient | quand deux sur trois sont tombés ; abattu en chemin, un pillard rend ce qu'il emporte |
| Palissade | ses portes se ferment devant eux. S'il existe une ouverture, ils en font le tour ; sinon ils abattent une longueur de 150 points de vie, 69 secondes pour un pillard seul. Ce qui tient encore est relevé après le raid |

| Geste | Effet |
|---|---|
| Clic droit sur un pillard | l'attaquer ; dans une mêlée, c'est lui que l'on désigne |
| Clic droit sur le sol | aller garder cet endroit. Un combattant sans ordre va de lui-même vers un pillard à moins de 35 m, ne le suit pas à plus de 55 m, puis reprend son poste |
| Double-clic | tous ceux du même métier à l'écran : habitants, défenseurs, frondeurs ou archers |
| Clic droit sur un arbre, un champ, un chantier | les combattants y vont, sans travailler |

- Une alerte dit combien ils sont et d'où ils viennent ; la petite carte les montre en rouge et son cadre bat jusqu'à la fin du raid. Un bilan suit.
- Une barre rouge marque chaque pillard, une barre verte chaque blessé du village. Derrière un arbre ou un mur, un pillard se devine en bleu, la
  couleur de sa ceinture ; les gens du village, en ocre.
- Un blessé se remet seul, 8 secondes après le dernier coup, d'un point toutes les 2 secondes.
- À zéro point de vie, on meurt : la place se libère, son chariot revient à la menuiserie.
- Un habitant envoyé au combat reprend ensuite son travail.
- Le jeu s'enregistre et se reprend en plein raid. Un village d'avant les combats se rouvre avec son premier raid dans quatre jours.

Essayé sans affichage [ordre de grandeur, une carte] : trois défenseurs, trois frondeurs ou trois archers repoussent seuls le premier raid sans perte ;
six combattants contre huit pillards, un mort au plus ; neuf contre quatorze, trois ou quatre morts. Sans défense, le premier raid coûte 60 nourriture.

- Fichiers : `bench/ages/combat.gd` (règles), `age2.gd` (données), `gens.gd`, `village.gd`, `monde.gd`, `commandes.gd`, `hud.gd`, `ordres.gd`,
  `corps.gd` et `dessin.gd` (armes, gestes, chute). Essai : `outils/tests/test_combat.gd`, en sept parties (former, raid, regles, palissade, ordres,
  ecran, reprise).

**Pas encore là** : les sons du combat. Les formations et l'attaque du repaire des pillards sont venues ensuite (partie 20). Les pillards ne brûlent rien et ne s'en prennent pas aux
bâtiments. La fluidité n'a pas été mesurée sur le PC du propriétaire.

## 18. Le passage à l'Âge III (validé par le propriétaire le 26 décembre 2026, avec tous ses choix)

Le village devient une cité de l'Antiquité. C'est l'entrée dans l'âge ; ses évolutions et ses autres bâtiments sont à la partie 19.

![La cité](ages/age3_cite.jpg)
![La forge](ages/age3_forge.jpg)
![Les habitants devant le centre administratif](ages/age3_gens.jpg)
![Ce qui a changé](ages/age3_fenetre.jpg)
![Les conditions du passage](ages/age3_conditions.jpg)
![L'accueil de l'Âge III](ages/accueil_03.jpg)

| Règle | |
|---|---|
| Où | La maison communautaire choisie, « Passer à l'Âge III » ; ou la Gestion, « Vers l'Âge III » |
| Obligatoire | Agriculture, Domestication animale et Techniques de stockage connues ; un grenier et trois champs en service ; 30 jours de nourriture |
| Au choix, deux sur quatre | irrigation et point d'eau ; cuivre ; marques administratives et stockage protégé ; poteries et tissus échangés avec des nomades |
| Prix | 800 nourriture et 600 bois |
| Durée | 3 jours du jeu, soit 6 minutes ; 4 min 30 avec Transmission des savoirs |
| Une condition se perd en route | la recherche attend et dit ce qui manque ; rien n'est perdu |

| Choix, validés le 26 décembre 2026 | |
|---|---|
| 30 jours de nourriture | 0,25 par personne et par jour : 2 250 pour 300 habitants. Ils doivent rester une fois le passage payé. Personne ne mange encore : « sans famine » est donc toujours vrai |
| Population | aucun nombre d'habitants à atteindre depuis le 27 décembre 2026 (partie 29) ; 320 personnes au plus. « Faire venir une famille », dès l'Âge II : 5 personnes d'un coup, 250 nourriture, 25 secondes, au même prix par personne |
| Échanges | au moins un échange de poteries et un de tissus, faits à l'atelier |

| Ce qui change | |
|---|---|
| Maison communautaire | devient le centre administratif, au même endroit |
| Grenier communautaire | devient le grenier : la cité garde deux fois plus de nourriture, 7 200 |
| Atelier de métallurgie primitive | devient la forge ; elle garde les recherches du cuivre |
| Les personnes | chacune est remplacée par un descendant, à la même place, au même travail, avec la même arme. Prénoms à la romaine, tuniques et manteaux [PI] |
| Réserves, autres bâtiments, routes, évolutions, bêtes | ne changent pas ; les raids continuent |

- La maison communautaire a maintenant trop de cases pour une rangée. Elles se rangent en pages : habitants et combattants, recherches de l'Âge II,
  recherches de l'Âge I s'il en reste. La dernière case montre la page suivante ; l'outil « Rechercher » ouvre directement celle des recherches.
- À l'écran : la date court de 8 000 à 800 av. J.-C., puis une fenêtre dit ce qui a changé. Couleurs, polices, musique et Gestion passent à
  l'Antiquité ; le jeu dit « la cité ».
- L'accueil suit la maquette « La nef » du propriétaire : colonnes de marbre, mosaïque qui se refait carreau par carreau à chaque choix, noms gravés.
  Le décor réduit seul sa finesse si la carte graphique peine.
- Vus de près, les jupes et les manteaux ne laissent plus passer les cuisses ni la tunique : corrigé pour les trois âges, à l'arrêt et en marche.
- Sauvegarde au format 7. Un village d'avant se rouvre à l'Âge II ; ses échanges déjà faits n'étaient pas comptés, il en faut un de chaque.
- Fichiers : `bench/ages/age3.gd` (données), `village.gd` (règles), `passage.gd` (annonce), `corps.gd` (habits), `ordres.gd` (pages),
  `bench/accueil/ages/decor_03.gd` (accueil), modèles `modeles/age_03/` faits par `outils/blender/ages/camp_jeu.py -- --age 3`. Essai :
  `outils/tests/test_age3.gd`, en cinq parties (texte, recherche, voies, ecran, garder).

La fluidité avec 300 personnes n'a pas été mesurée sur le PC du propriétaire : sans affichage, les règles prennent 1,8 ms par image sur la machine de
travail.

## 19. La cité de l'Âge III (validée par le propriétaire le 26 décembre 2026, avec tous ses choix)

Quatorze évolutions, cinq bâtiments neufs et le rempart. Le camp militaire et ses deux évolutions (Infanterie organisée, Machines de siège) sont
en partie 20.

![La cité](ages/cite_ensemble.jpg)
![Le marché](ages/cite_marche.jpg)
![Le bâtiment civique et le temple](ages/cite_temple.jpg)
![L'aqueduc](ages/cite_aqueduc.jpg)
![Un village](ages/cite_village.jpg)
![Un pont](ages/cite_pont.jpg)
![Une caravane](ages/cite_caravane.jpg)
![Le rempart](ages/cite_rempart.jpg)
![Vendre et acheter](ages/cite_menu.jpg)

| Évolution | Où | Ce qu'elle change dans le jeu |
|---|---|---|
| Administration territoriale | centre | on bâtit à moins de 150 m du centre, puis à moins de 300 m |
| Architecture en pierre | centre | une longueur de mur a 300 points de vie au lieu de 150 ; ouvre le rempart et le temple |
| Travail du fer | forge | bois et pierre récoltés + 50 % |
| Monnaie | centre | l'or devient des pièces ; ouvre le marché |
| Écriture | centre | recherches 25 % plus rapides ; ouvre le bâtiment civique |
| Lois et fiscalité | bâtiment civique | 1 pièce par habitant et par jour, tant qu'un bâtiment civique est en service |
| Routes commerciales | marché | ouvre les caravanes |
| Réseaux de production | centre | ouvre le village, dépôt éloigné |
| Domaines autonomes | village | 100 habitants de plus par village, qui se nourrissent seuls |
| Cultes communs | temple | production + 25 % à moins de 50 m d'un temple |
| Ingénierie civile | centre | routes pavées, on y marche moitié plus vite ; ponts |
| Conduites d'eau | centre | ouvre l'aqueduc : la moitié d'habitants en plus par logement |
| Diplomatie | bâtiment civique | ouvre l'alliance |
| Araire | forge | grain récolté + 25 % : quatre paysans font le travail de cinq |

| Bâtiment | Prix | À savoir |
|---|---|---|
| Marché | 200 bois, 100 pierre | vend et achète par lots de 100 |
| Bâtiment civique | 100 bois, 250 pierre | lois, impôt, alliances |
| Village | 250 bois, 100 pierre | à 70 m au moins du centre et d'un autre village ; reçoit tout, garde 1 800 nourriture de plus |
| Temple | 80 bois, 300 pierre | deux temples au même endroit ne donnent pas plus qu'un |
| Aqueduc | 60 bois, 300 pierre | au bord de l'eau ; un seul suffit |
| Rempart | 6 pierre par longueur | la palissade déjà posée se change toute seule, portes comprises |

Avec Outils de construction (Âge I), ces prix baissent d'un quart, comme les autres.

| Le commerce | |
|---|---|
| Prix normal | 100 bois, 100 pierre ou 100 nourriture valent 20 pièces, comme l'or des nomades à l'Âge II |
| Taxe | 20 % à l'achat et à la vente ; plus rien une fois allié |
| Le prix bouge | 10 % à chaque lot, entre 0,3 et 3 fois le prix normal ; il revient en 5 jours. Acheter puis revendre ne rapporte jamais |
| Caravanes | 100 bois et 50 nourriture ; 3 par marché. Elles vont et viennent seules, sans personne à diriger |
| Cités voisines, noms inventés | Korra, 40 pièces par voyage ; Thalis, 90 ; Ombrane, 190. Plus c'est loin, plus le voyage est long et rapporte |
| Alliance | 150 pièces, une seule à la fois. À chaque raid, l'alliée envoie 6 défenseurs que l'on dirige ; ils repartent ensuite et ne comptent pas dans les habitants |

| Routes et ponts | |
|---|---|
| Route pavée | 2 pierres tous les 2 m ; celles déjà tracées se pavent gratuitement |
| Pont | l'outil Route franchit l'eau tout seul, en ligne droite, sur 44 m au plus : 5 pierres et 3 bois de plus tous les 2 m |
| Dessous | les bateaux passent |
| Effacer | un bout de pont effacé l'enlève tout entier ; qui était dessus regagne la rive |

- Le menu « Bâtir » a trois pages : Cité, Maisons et ateliers, Nourriture. Le centre administratif a une page par âge où il reste à chercher. Le marché en a
  deux : vendre et acheter, puis les caravanes.
- Les habitants des villages se voient dans l'infobulle de la population et dans la Gestion. Ils paient l'impôt et ne se dirigent pas.
- Pour l'instant, seuls les murs reçoivent des coups : « bâtiments × 2 en points de vie » ne compte que pour eux. Le jeu le dit.
- Sauvegarde au format 8. Les parties d'avant se rouvrent.
- Fichiers : `bench/ages/age3.gd` (données), `cite.gd` (marché, impôt, caravanes, alliance, villages, temples), `routes.gd` et `monde.gd` (ponts,
  pavés), `village.gd`, `ordres.gd`, `dessin.gd`, `dessin_routes.gd`. Modèles : `outils/blender/ages/age03_batir.py`. Essai :
  `outils/tests/test_cite.gd`, en neuf parties (donnees, effets, marche, voisins, ponts, villages, menus, vue, sauver).

La fluidité n'a pas été mesurée sur le PC du propriétaire.

## 20. L'armée de l'Âge III (validée par le propriétaire le 27 décembre 2026, avec tous ses choix)

Un bâtiment, deux évolutions, trois soldats, quatre formations, et le repaire fortifié des pillards, accepté par le propriétaire le 26 décembre : le
détruire arrête les raids.

![Le camp militaire](ages/armee_camp.jpg)
![Les trois soldats](ages/armee_soldats.jpg)
![Le carré](ages/armee_carre.jpg)
![Le repaire](ages/armee_repaire.jpg)
![L'assaut](ages/armee_assaut.jpg)
![La brèche](ages/armee_breche.jpg)
![Tout s'écroule](ages/armee_chute.jpg)

Le camp militaire coûte 200 bois et 100 pierre, un quart de moins avec Outils de construction. Il lui faut une route, comme aux autres. On y cherche
l'Infanterie organisée, puis les Machines de siège.

| Soldat [PI] | Prix | Temps | Points de vie | Coup | Marche | Rôle |
|---|---|---|---|---|---|---|
| Infanterie légère | 60 nourriture, 30 bois | 20 s | 50 | 6 toutes les 1,2 s | + 20 % | poursuivre, contourner |
| Infanterie lourde | 80 nourriture, 60 pierre | 30 s | 90 | 9 toutes les 1,5 s | − 15 % | tenir le premier rang |
| Machine de siège | 50 nourriture, 200 bois, 50 pierre | 60 s | 150 | 12 toutes les 2,4 s, 5 fois plus aux murs | − 40 % | un bélier poussé par une personne ; il ne frappe que les murs |

Les points de vie et les dégâts augmentent avec les évolutions, comme ceux du défenseur. Chaque soldat compte parmi les habitants.

| Formation [PI] | Effet |
|---|---|
| Libre | aucun |
| Ligne | deux rangs de front : dégâts + 20 % |
| Colonne | trois de front : marche + 25 % |
| Carré | serrés : dégâts reçus − 30 %, marche − 20 % |

Elle compte à partir de cinq combattants de la même formation, à moins de 8 m. Tous vont alors au pas du plus lent, l'infanterie lourde devant, les
tireurs derrière, les machines en dernier.

| Repaire des pillards [PI] | |
|---|---|
| Où | de 230 à 340 m du centre administratif ; il apparaît au passage à l'Âge III, ou à la réouverture d'une cité déjà à l'Âge III |
| Ce qu'il est | une enceinte carrée de 22 m, une porte tournée vers la cité, la maison du chef au milieu |
| Points de vie | 1 200 par longueur d'enceinte, 2 000 pour la maison du chef |
| Gardes | 12, à l'arc jusqu'à 30 m ; une flèche tirée par-dessus l'enceinte ne leur fait que la moitié. Un garde tombé est remplacé au bout d'un jour, si personne ne les menace |
| Raids | ils partent de sa porte. Les gardes restent chez eux |
| Le prendre | ouvrir une brèche, entrer, abattre la maison du chef. Tout s'écroule, les gardes s'enfuient, et il n'y a plus jamais de raid |
| Flèches et pierres | un quart de leurs dégâts contre l'enceinte |
| Autour | on ne bâtit pas à moins de 60 m tant qu'il est debout |

Assauts simulés, trois tirages chacun, sans évolution d'armes en plus : ce sont des ordres de grandeur, pas une partie jouée.

| Armée | Résultat |
|---|---|
| 10 archers, ou 10 fantassins légers | perdu |
| 20 archers | gagné en 160 s, 3 à 5 morts |
| 20 fantassins légers | gagné en 100 à 130 s, 12 à 15 morts |
| 12 fantassins lourds | gagné en 90 à 100 s, 5 ou 6 morts |
| 12 fantassins lourds et 2 machines | gagné en 60 à 70 s, 3 ou 4 morts |
| les mêmes en carré | gagné en 60 à 65 s, 1 ou 2 morts |

- Clic droit sur l'enceinte, sur la maison du chef ou sur un garde : le groupe se partage les longueurs voisines, une machine par longueur, cinq fantassins à
  côté. Une fois la brèche ouverte, il entre de lui-même et va jusqu'au bout.
- Le cadran a un huitième outil, Formation, dès l'Âge III. Choisir des combattants seuls l'ouvre ; au clavier, B puis une lettre.
- Le camp militaire choisi, un clic droit sur la carte dit où iront les soldats formés.
- Le repaire est en rouge sur la petite carte et sur le plan de Gestion. L'aide a une partie « L'armée ».
- Corrigé en route : quand la seule personne choisie mourait au combat, sa fiche restait ouverte. Ce défaut datait de l'Âge II.
- Sauvegarde au format 9. Les parties d'avant se rouvrent.
- Fichiers : `bench/ages/age3.gd` (données), `repaire.gd` (repaire, assaut), `combat.gd` (formations), `gens.gd` (rangs, marche), `dessin_armee.gd`
  (machines, repaire), `ordres.gd`, `commandes.gd`. Modèles : `outils/blender/ages/age03_armee.py`. Essai : `outils/tests/test_armee.gd`, en huit
  parties (nombres, soldats, formations, repaire, assaut, machine, ecran, reprise).

**Pas encore là** : la fluidité n'a pas été mesurée sur le PC du propriétaire. Les zones sont à la partie 21.

## 21. Les zones de l'Âge III (validées par le propriétaire le 27 décembre 2026, avec tous leurs nombres)

> La façon dont une zone se remplit a changé depuis, à la demande du propriétaire : elle est dans la partie 28. Les lignes d'ici sont à jour.

Les règles sont celles que le propriétaire a validées le 24 décembre (`docs/ARBRE_DES_AGES.md`, partie 4) : deux zones, « S'installer », la part du
marché, un pouvoir par monument, le coup de main. Ce qui suit marqué [PI] n'y était pas chiffré.

![Des fermes et leurs champs](ages/zones_fermes.jpg)
![Le quartier](ages/zones_quartier.jpg)
![Un habitant et sa fiche](ages/zones_habitant.jpg)
![Tracer une zone](ages/zones_tracer.jpg)
![Votre part, au marché](ages/zones_marche.jpg)
![Les zones dans Gestion](ages/zones_gestion.jpg)

| Zone | S'ouvre | Chacun y bâtit [PI] | Une famille [PI] |
|---|---|---|---|
| Agricole | dès l'Âge III, avec un grenier en service | une ferme et son champ : 80 bois, 20 pierre, 40 s | jusqu'à 5 personnes |
| Résidentielle | avec Architecture en pierre et le centre administratif en service | une maison : 60 bois, 60 pierre, 50 s ; il travaille ailleurs dans la cité | jusqu'à 10 personnes |

Outils de construction enlève un quart du prix, comme pour les bâtiments. L'aqueduc augmente la place de moitié : 7 et 15 personnes.

| Geste | Effet |
|---|---|
| V, ou l'outil Zones, puis glisser | Tracer une zone le long d'une route, et la payer. Le pointeur dit combien de parcelles, et leur prix. Les bâtiments y poussent seuls |
| Effacer une zone | Le tracé disparaît, ce qui est bâti reste |
| Des travailleurs, clic droit sur un bâtiment vide ou dans la zone | S'installer, un par bâtiment. Un combattant y va seulement. Avec Ctrl, tous y vont seulement |
| Un nouvel ordre avant que la maison soit finie | L'installation est annulée, le bâtiment attend quelqu'un d'autre |
| Clic sur un habitant, une ferme, le sol d'une zone | Sa vie, qui y habite, ce que la zone contient |
| Coup de main, dans l'outil Zones | 10 habitants, les plus proches du centre, se dirigent de nouveau pendant 2 jours |
| Clic sur le grenier, sur le centre administratif | Grande moisson, Appel aux familles ; 15 jours d'attente entre deux |

| La vie d'un habitant [PI] | |
|---|---|
| Sans ouvrage | un travailleur sans rien à faire depuis une minute s'installe de lui-même dans un bâtiment vide. Il en reste toujours 8 à diriger |
| Métier | paysan dans sa ferme ; dans le quartier, d'abord les champs, l'élevage et les ateliers libres, puis le marché et les bâtiments publics |
| Places | marché et bâtiment civique 4 ; temple, forge, menuiserie, stockage et grenier 2 |
| Salaire | 15 pièces pour un jour entier de travail, dès la monnaie ; un paysan vend sa récolte au marché |
| Nourriture | 5 par personne et par jour. Une ferme nourrit sa famille et 4 autres habitants. Un paysan dont la récolte tarde ou ne suffit pas complète au marché |
| Marché | sans lui, les paysans donnent tout à la réserve et les familles ne grandissent pas. Avec lui, votre part va à la réserve, le reste à leur table et au marché, qui en garde 1 500 |
| Votre part | 10, 20 ou 30 %, sur la fiche du marché ; 20 au départ |
| Humeur | une part légère et un marché à moins de 60 m la font monter ; une part lourde, la faim et l'absence de métier la font baisser |
| Arrivées | une personne par famille et par jour ; moitié moins si elle est mécontente, moitié plus si elle est contente ; aucune si elle a faim ou si la route est coupée |
| Mort | la famille garde la maison ; un jour plus tard, l'un des siens prend sa suite |

- Une ferme et son champ ne vont pas l'un sans l'autre : démolir l'un démolit l'autre, et la personne redevient travailleur.
- Les habitants installés ne prennent plus de place dans vos logements et ne font plus grossir les raids. En haut de l'écran : ceux que vous logez, et
  dessous tous les habitants de la cité.
- Une parcelle demande une route en service, un sol presque plat, ni pierre ni baies. Ses arbres sont abattus quand le bâtiment pousse. Les maisons
  suivent la route, chacune a sa porte devant.
- Fermes et maisons ont chacune deux modèles. Les paysans portent un chapeau de paille.
- Le Cadran a un neuvième outil, Zones, dès l'Âge III. Gestion a une ligne de plus, Zones, avec ses couleurs sur le plan. L'aide aussi.
- Sauvegarde au format 10. Les parties d'avant se rouvrent, sans zone tracée.
- Fichiers : `bench/ages/age3.gd` (nombres), `zones.gd` (règles), `dessin_zones.gd` (tracé au sol), `gens.gd`, `village.gd`, `commandes.gd`, `ordres.gd`,
  `hud.gd`, `gestion_camp.gd`, `plan_camp.gd`. Modèles : `outils/blender/ages/age03_zones.py`. Essai : `outils/tests/test_zones.gd`, en dix parties
  (nombres, tracer, pousser, installer, seuls, vivre, quartier, pouvoirs, ecran, reprise).

Les zones suivantes sont venues ensuite : commerciale (partie 27), industrielle (partie 34). La transformation rue par rue est dans la partie 22. Les personnes que vous dirigez ne mangent toujours pas.
Une partie n'a pas été jouée à la main du début à la fin de l'âge. La fluidité n'a pas été mesurée sur le PC du propriétaire.

## 22. Le passage à l'Âge IV (validé par le propriétaire le 27 décembre 2026, avec tous ses choix)

Les conditions, la recherche et la transformation rue par rue sont celles que le propriétaire a validées (`docs/ARBRE_DES_AGES.md`). Ce qui suit
marqué [PI] n'y était pas chiffré.

![La ville se refait rue par rue](ages/age4_rues.jpg)
![Une maison par sa charpente](ages/age4_charpente.jpg)
![La ville refaite](ages/age4_ville.jpg)
![Les habits du Moyen Âge](ages/age4_gens.jpg)
![Ce que la recherche annonce](ages/age4_recherche.jpg)
![Un grand raid devant le centre](ages/age4_raid.jpg)
![Une fenêtre dit ce qui a changé](ages/age4_annonce.jpg)
![L'accueil à l'Âge IV](ages/age4_accueil.jpg)

| Condition | Remplie quand |
|---|---|
| Savoirs de la cité | Administration territoriale, Architecture en pierre et Monnaie connues |
| Ouvrages | une forge, un grenier et un marché en service |
| Rempart | 10 longueurs terminées [PI], portes comprises, avec Architecture en pierre |
| Crise | traversée une fois la recherche lancée |
| Deux au choix sur quatre | trois villages qui se nourrissent seuls ; Lois et fiscalité ; un temple en service et Cultes communs ; une caravane qui circule pendant la crise |

La recherche se lance au centre administratif : 1 200 nourriture, 800 pierre, 5 jours, un quart de moins avec l'Écriture et avec la Transmission des
savoirs. Une crise commence aussitôt, tirée au sort. L'infobulle, l'arbre et la Gestion disent avant de lancer ce qu'il vaut mieux avoir pour chacune.

| Crise [PI] | Ce qui se passe | Tenue si | Prévoir |
|---|---|---|---|
| Mauvaise récolte, 2 jours | les champs donnent moitié moins, même déjà mûrs ; votre réserve nourrit les familles quand le marché est vide | jamais plus de 15 % des familles affamées pendant une demi-journée | la moitié de leurs repas pour deux jours, en plus du prix |
| Commerce coupé, 2 jours | ni marché ni impôt ; la caisse paie 1 pièce pour 4 habitants et par jour ; une seule cité reste joignable, l'alliée ou la plus proche | la caisse n'est jamais vide pendant une demi-journée | 1 pièce pour 2 habitants |
| Grand raid | 30 pillards arrivent un quart de jour après l'alerte et vont droit au centre, qui a 3 000 points de vie | ils sont repoussés avant qu'il tombe | 15 combattants et un rempart fermé |

- Le manque s'efface quand le pain ou l'argent revient. Les raids ordinaires attendent la fin de la crise. Le repaire détruit, le grand raid ne vient plus.
- Crise perdue : la recherche s'arrête, son prix est rendu en entier, le centre est relevé, personne ne part. On relance quand on veut, avec une nouvelle
  crise tirée au sort. Une recherche annulée en pleine crise ne l'arrête pas.
- Un bandeau sous la pastille du milieu dit la crise, le temps qui reste, ce qui baisse, et combien de temps la cité tient encore. Des pillards qui
  s'enfuient, il le dit aussi.

| Ce qui change à l'Âge IV | |
|---|---|
| Le centre administratif | devient le bâtiment administratif, au même endroit |
| La ville | se refait rue par rue en 4 jours, dans chaque zone à la fois, du monument vers le bord |
| Une rue | va d'un carrefour à l'autre, 8 maisons au plus [PI] ; elle coûte 5 pierres par maison [PI] et attend si la pierre manque |
| Une maison | passe par sa charpente, l'une après l'autre. Une maison posée à la main change avec la rue si elle est dans une zone, sinon elle reste |
| Une maison neuve | est déjà du Moyen Âge |
| Les habitants | restent chez eux, avec le même travail ; leurs descendants portent un prénom et des habits du Moyen Âge |
| Les travaux | s'arrêtent et reprennent d'un clic sur le bandeau |

- Tout le reste demeure : réserves, bâtiments, routes, zones, évolutions, soldats. Les évolutions des âges d'avant se cherchent encore.
- L'accueil prend le décor du Moyen Âge de la maquette du propriétaire : la porte aux pentures forgées, un vitrail par choix, la rosace sur la ville sous
  l'orage. La charge sur le PC du propriétaire n'est pas mesurée ; Paramètres › Interface › Animations : Réduites l'allège.
- Les nombres à partir de 1 000 s'écrivent partout avec une espace : « 1 200 ».
- Corrigé, un défaut présent depuis l'Âge II : dès qu'un pillard paraissait, les habitants cachés par un toit ou un arbre se voyaient en bleu comme lui.
  Ils restent en ocre.
- Sauvegarde au format 11, en pleine crise, en plein siège et en pleins travaux. Une cité d'avant se rouvre à l'Âge III, sans crise.
- Fichiers : `bench/ages/age4.gd` (nombres), `crise.gd`, `rues.gd` (règles), `bandeau.gd` (écran), `village.gd`, `combat.gd`, `corps.gd`. Modèles :
  `outils/blender/ages/age04_ville.py`. Accueil : `bench/accueil/ages/decor_04.gd` et ses ombrages. Essai : `outils/tests/test_age4.gd`, en onze parties
  (texte, conditions, recolte, commerce, raid, defense, passer, rues, ecran, garder, accueil).

**La suite** est dans la partie 24. Une partie n'a pas été jouée à la main du début à la fin de l'âge : la cité d'essai a été bâtie
par un programme, avec des réserves toujours pleines.

## 23. Le début de partie : un endroit choisi sur une planète, puis le camp (demandé puis validé par le propriétaire le 27 décembre 2026, avec tous ses choix)

Demande du propriétaire, le 27 décembre 2026 : choisir son emplacement dans le système solaire et sur la planète de son choix, exactement comme dans CITÉ,
puis arriver à l'Âge I avec huit personnes, dont une tire une charrette avec de quoi bâtir la grande tente communautaire. Avant cette correction,
« Nouvelle partie » ouvrait encore la ville de CITÉ.

![Le choix du carré](ages/depart_carre.jpg)
![L'arrivée](ages/depart_arrivee.jpg)
![La charrette](ages/depart_charrette.jpg)
![La grande tente en chantier](ages/depart_chantier.jpg)
![Le camp vu de haut, en repartant vers la planète](ages/depart_haut.jpg)

| Étape | Ce qui se passe |
|---|---|
| Nouvelle partie | le système, puis la difficulté, comme dans CITÉ |
| Le système et la planète | la même vue que dans CITÉ : planètes, lunes, zoom jusqu'au carré |
| Un carré | le panneau dit ce qu'il vaut, son eau, la taille de la carte et le nom du camp. « Installer le camp ici » |
| L'arrivée | on zoome ; le camp s'ouvre derrière la planète, sans écran de chargement |
| Le premier matin | huit personnes entrent à pied, l'une tire la charrette, jusqu'à l'endroit choisi pour elles |
| La grande tente | « Bâtir » ne propose qu'elle. Elle se pose où l'on veut ; la charrette y va seule ; les huit la montent |
| Ensuite | la partie de l'Âge I commence : récoltes, évolutions, bâtiments, routes |
| Repartir | s'éloigner toujours plus, ou Pause › Retour à la planète. Le camp s'enregistre |
| Revenir | zoomer sur le camp, ou « Continuer » à l'accueil |

| Choix [PI] | |
|---|---|
| La charrette porte | 120 bois et 20 pierre, juste le prix de la grande tente |
| Facile | 100 nourriture et 100 bois de plus, des raids de 30 % plus petits |
| Difficile | rien de plus, des raids de 40 % plus gros |
| Avant la grande tente | aucun autre bâtiment, aucune recherche, aucune route ; on peut déjà récolter, et la charrette sert de dépôt |
| La tirer | à 70 % de l'allure d'une personne ; un clic droit choisit qui la tire |
| Un carré trop accidenté | refusé, et le panneau le dit : il faut 55 000 m² de terrain plat d'un seul tenant |
| Pendant l'absence du joueur | le temps s'arrête au camp |
| Sans eau sur la carte | pas de poisson |
| Une lune, une planète sans air | les mêmes arbres, bêtes et ressources qu'ailleurs : sinon la partie serait impossible |
| Plus grande carte | plus de baies, de pierre et de terres fertiles, dans la même proportion |

- Le bouton « Âge I : le camp » n'est plus à l'accueil. Un camp commencé avant se retrouve par « Continuer » ou « Charger une partie », sous le nom
  « Camp hors planète ».
- La carte du camp a trois tailles, comme dans CITÉ : 768 m, 1,15 km ou 1,54 km de côté.
- Terraformer un carré et relier deux villes ne sont pas proposés dans une partie qui commence à l'Âge I.
- Un camp enregistré par planète et par carré, dans le dossier de la partie. Sauvegarde au format 13. Les parties d'avant se rouvrent.

| Mesures (machine de travail, sans carte graphique) | 768 m | 1,15 km | 1,54 km |
|---|---|---|---|
| Ouverture, cachée derrière la planète | 4,9 s | 5,6 s | 7,1 s |
| Un pas de temps | 0,07 ms | 0,07 ms | 0,07 ms |
| Huit personnes envoyées à l'autre bout, au pire | 19 ms | 40 ms | 97 ms |
| Mémoire | 251 Mo | 304 Mo | 384 Mo |

- Fichiers : `bench/planete/` (planete, planete_lien, descente, remontee, raccord), `bench/parties.gd`, `bench/ui/nouvelle.gd`, `bench/ui/charger.gd`,
  `bench/ages/camp.gd`, `village.gd`, `gens.gd`, `monde.gd`, `sauvegarde.gd`. Modèles : `outils/blender/ages/age01_depart.py`. Essais :
  `outils/tests/test_depart.gd` (arrivee, tente, loin, souris, garder) et `outils/tests/test_planete_camp.gd` (textes, parcours, retour, mondes).

**Pas encore là** : plusieurs camps d'une même planète ne s'échangent rien. La fluidité du passage n'a pas été mesurée sur le PC du propriétaire.

## 24. La ville de l'Âge IV (validée par le propriétaire le 27 décembre 2026, avec tous ses choix)

Neuf des douze évolutions et les bâtiments civils de `docs/ARBRE_DES_AGES.md`. Les trois autres sont celles de l'armée, partie 26. La zone commerciale
est dans la partie 27.

![La ville](ages/ville4_large.jpg)
![La Grande Halle et ce qu'elle vend](ages/ville4_halle.jpg)
![Le moulin](ages/ville4_moulin.jpg)
![Un navire marchand](ages/ville4_navire.jpg)
![Les maisons à étages](ages/ville4_etages.jpg)
![L'université](ages/ville4_universite.jpg)
![L'arbre des évolutions](ages/ville4_arbre.jpg)

| Évolution | Où | Demande | Prix | Ce qu'elle change |
|---|---|---|---|---|
| Artisanat urbain | bâtiment administratif | rien | 300 bois, 200 pièces | l'atelier |
| Réseaux marchands | marché | rien | 300 bois, 200 pièces | ce marché devient la Grande Halle ; chaque vente, chaque caravane et chaque navire rapportent moitié plus |
| Métallurgie | forge | rien | 300 bois, 200 pièces | la pierre et le fer rentrent moitié plus vite |
| Techniques de construction | bâtiment administratif | rien | 300 bois, 200 pièces | un étage de plus : deux fois plus d'habitants par maison ; l'université et le chantier naval |
| Charrue lourde | domaine | rien | 300 bois, 200 pièces | récolte + 25 %, et les terres pauvres valent les fertiles |
| Moulins | domaine | rien | 300 bois, 200 pièces | le grenier devient moulin ; le grain nourrit un quart de plus |
| Imprimerie | université | Métallurgie | 300 bois, 200 pièces | l'atelier d'imprimerie ; recherches plus courtes d'un quart |
| Navigation maritime et fluviale | chantier naval | rien | 300 bois, 200 pièces | le navire marchand |
| Collier d'épaule | domaine | Animaux de trait | 150 bois, 100 pièces | un chariot porte 10 charges au lieu de 5 |

| Bâtiment | Prix [PI] | Ce qu'il fait |
|---|---|---|
| Domaine seigneurial | 200 bois, 250 pierre | recherches des champs ; les paysans y portent aussi leur récolte |
| Atelier | 180 bois, 80 pierre | deux artisans font des biens : 5 bois et 5 pierre pour un, vendus 3 fois plus cher que les matières |
| Atelier d'imprimerie | 220 bois, 120 pierre | deux imprimeurs font des livres : 10 bois pour un, vendus 5 fois plus cher [PI] |
| Université | 150 bois, 400 pierre | recherches du savoir |
| Chantier naval | 300 bois, 100 pierre | au bord d'une eau assez profonde ; deux navires au plus [PI] |
| Grande Halle | ne se bâtit pas | un marché le devient ; une seule par ville ; démolie, un autre marché prend sa suite |
| Moulin | ne se bâtit pas | le grenier le devient, au même endroit, avec sa réserve |

- Biens et livres se vendent au marché par dix, et ne s'y achètent pas. Le prix baisse à chaque lot et revient en cinq jours.
- Acheter puis revendre ne rapporte jamais, même avec les Réseaux marchands : le gain ne va pas à ce que l'on a acheté.
- Un navire coûte 400 bois et 150 pièces [PI]. Il descend la rivière jusqu'au bord de la carte, reste absent aussi longtemps qu'une caravane, et rapporte
  5 fois ce qu'elle rapporte : 200, 450 ou 950 pièces selon la cité. Il couche son mât sous les ponts.
- Les fermes n'ont pas d'étage [PI]. Les maisons déjà refaites prennent leur étage tout de suite ; celles que les travaux n'ont pas touchées restent comme
  elles sont.
- Le menu « Bâtir » a une page de plus, « Ville ». L'arbre commence par l'Âge IV. Gestion compte 58 évolutions et réunit les objets d'artisans en un bouton
  dès qu'il y en a trois sortes.
- Sauvegarde au format 12, puis 13 avec le début de partie.
- Fichiers : `bench/ages/age4.gd` (nombres), `cite.gd`, `village.gd`, `gens.gd`, `monde.gd` (règles), `ordres.gd`, `dessin.gd`, `arbre.gd`, `hud.gd`,
  `gestion_camp.gd` (écran). Modèles : `outils/blender/ages/age04_batir.py`. Essai : `outils/tests/test_ville4.gd`, en huit parties (donnees, effets, etages,
  ateliers, halle, navires, menus, sauver).

La zone commerciale, ses commandes et ses foires sont dans la partie 27, le passage à l'Âge V dans la partie 31.

## 25. Les personnes et leurs mouvements (demandés puis validés par le propriétaire le 27 décembre 2026)

Le propriétaire a demandé que les mouvements des personnes viennent de la **Universal Animation Library** de Quaternius. Sa version libre est
sous licence CC0 : elle peut servir, être modifiée et diffusée sans condition. Les Crédits du jeu la citent.

![Les mouvements transposés sur les habitants](ages/personnes_gestes.jpg)

- **Pris dans la bibliothèque** : attente, marche, course, conversation, travail à genoux, poussée, coup d'épée, chute. La visée, le tir, le
  rechargement et la position assise y sont aussi, pour l'arbalétrier et le chevalier.
- **Restent les nôtres**, faute de modèle dans la version libre : hache, pioche, houe, lance, arc, fronde, pique, pêche. Leurs appuis sont refaits :
  un pied devant, un pied derrière, à plat.
- La bibliothèque n'offre qu'un mannequin sans visage ni habits. Ce sont donc ses mouvements que l'on reprend, sur nos habitants habillés selon l'âge.
- Les personnes ont maintenant des mains et des pieds articulés. Les outils sont dans la main, les robes longues suivent les jambes.
- Le pied posé ne glisse plus : le pas suit la vitesse. Au-dessus de 2,4 m/s, elles trottent ; elles marchent de nouveau sous 2 m/s [PI].
- Leur course va à 5 m/s, nos gens à 3 : le trot du jeu est à mi-chemin de leur marche et de leur course [PI].
- Au marché, les clients se penchent sur les paniers puis parlent ; le marchand de la caravane parle pendant qu'on charge [PI].
- Une personne coûte 6 millionièmes de seconde par image au lieu de 4.
- Fichiers : `modeles/gens/` (mouvements, licence, origine), `outils/animations/transposer.gd` (pour les refaire), `bench/ages/corps.gd`,
  `bench/ages/dessin.gd`. Essai : `outils/tests/test_gestes.gd`.

![Au marché de l'Âge IV](ages/personnes_marche.jpg)

**Pas encore là** : les gestes de ferme, de coupe et de combat de la deuxième bibliothèque du même auteur, que cette machine ne peut pas télécharger.

## 26. L'armée de l'Âge IV (validée par le propriétaire le 27 décembre 2026, avec tous ses choix)

Les trois dernières évolutions, l'arsenal et le château fort de `docs/ARBRE_DES_AGES.md`. Ce qui est marqué [PI] n'y était pas chiffré.

![Le château fort](ages/armee4_chateau.jpg)
![L'armée](ages/armee4_soldats.jpg)
![L'assaut du fort de pierre](ages/armee4_assaut.jpg)
![On court s'abriter](ages/armee4_abri.jpg)
![Un pillard sur trois est en armure](ages/armee4_pillards.jpg)
![Les tenues de près](ages/armee4_tenues.jpg)

| Évolution | Où | Demande | Prix | Ce qu'elle change |
|---|---|---|---|---|
| Arbalète | château fort | rien | 300 bois, 200 pièces | ouvre l'arbalétrier, dont les carreaux percent les armures |
| Protections défensives | forge | Métallurgie | 300 bois, 200 pièces | qui porte une arme gagne + 50 % de points de vie et des mailles ; ouvre le chevalier |
| Poudre et artillerie | arsenal | rien | 600 bois, 400 pièces | ouvre la bombarde, que la pierre n'arrête pas |

| Bâtiment [PI] | Demande | Prix | Rôle |
|---|---|---|---|
| Arsenal | Métallurgie | 250 bois, 250 pierre | on y forme les bombardes ; trois armuriers |
| Château fort | Métallurgie, Techniques de construction | 300 bois, 800 pierre | tient une région, abrite ses habitants ; on y forme arbalétriers et chevaliers |

Avec Outils de construction, chacun coûte un quart de moins. Il leur faut une route, comme aux autres.

| Soldat [PI] | Prix | Temps | Points de vie | Coup | Marche | Rôle |
|---|---|---|---|---|---|---|
| Arbalétrier | 70 nourriture, 40 pièces | 30 s | 35 | 6 toutes les 2,2 s, à 26 m ; 12 sur une armure | normale | abattre les pillards en armure et les gardes du fort |
| Chevalier | 120 nourriture, 75 pièces | 45 s | 110 | 12 toutes les 1,5 s | + 90 % | arriver le premier, tenir longtemps |
| Bombarde | 200 bois, 100 pierre, 150 pièces | 90 s | 120 | 200 toutes les 5 s contre un mur, à 40 m | − 50 % | percer les murs de pierre ; elle ne frappe que les murs |

La portée est donnée avec les évolutions d'armes de l'Âge I. Les points de vie et les dégâts augmentent avec les évolutions, comme ceux des autres.

| Château fort [PI] | |
|---|---|
| Tirer | une volée toutes les 2 s sur les pillards à moins de 45 m : deux tireurs, et un de plus par tranche de cinq personnes à l'abri |
| Abriter | 50 personnes sans arme. Clic droit sur le château, ou le bouton « Sonner l'alarme », qui appelle ceux qui sont à moins de 90 m |
| Ressortir | le bouton « Faire sortir » ; après une alarme, chacun ressort seul à la fin du raid. Dans les deux cas, il reprend son travail |

| Les pillards à l'Âge IV [PI] | |
|---|---|
| Leur fort | ils rebâtissent le repaire en pierre, au même endroit, au moment du passage, même si la cité avait détruit l'ancien. Un raid ne vient pas avant quatre jours |
| La pierre | elle ne laisse passer qu'un quart des coups, sauf ceux d'une bombarde |
| Les gardes | douze, tous en armure. Ils voient venir à 47 m, plus loin que la bombarde ne tire |
| Les raids | un pillard sur trois porte une armure, qui double ses points de vie |
| Le détruire | comme à l'Âge III : une brèche, puis le donjon du chef. Il n'y a alors plus jamais de raid |

Assauts simulés, deux tirages chacun, avec les trois évolutions de l'armée : ce sont des ordres de grandeur, pas une partie jouée.

| Armée | Résultat |
|---|---|
| 20 fantassins lourds | perdu, ou gagné en 350 s avec 15 morts |
| 20 fantassins lourds et 2 machines de siège | gagné en 155 à 160 s, 8 morts |
| 12 fantassins lourds et 2 bombardes | gagné en 51 s, 1 mort |
| 12 chevaliers et 2 bombardes | gagné en 50 s, aucun ou 1 mort |
| 20 arbalétriers et 2 bombardes | gagné en 52 s, 3 ou 4 morts |
| 10 fantassins lourds, 5 chevaliers, 5 arbalétriers, 3 bombardes | gagné en 38 à 43 s, aucun mort |

- Sur un mur du fort, le pointeur dit « très long sans bombarde » quand le groupe n'en a pas.
- La fenêtre du passage à l'Âge IV annonce le fort, et l'aide a deux lignes de plus.
- Corrigé en route : à la porte du château, ceux qui étaient déjà dedans repoussaient ceux qui arrivaient.
- Sauvegarde au format 14. Les parties d'avant se rouvrent ; à l'Âge IV, un message y annonce le fort de pierre.
- Fichiers : `bench/ages/age4.gd` (données), `chateau.gd` (château fort), `repaire.gd` (fort de pierre), `combat.gd` (armures), `gens.gd` (abri),
  `corps.gd` (tenues, mailles, cheval), `dessin_armee.gd` (bombarde, fort). Modèles : `outils/blender/ages/age04_armee.py`. Essai :
  `outils/tests/test_armee4.gd`, en huit parties (donnees, former, armure, fort, bombarde, chateau, ecran, sauver).

**Pas encore là** : la fluidité n'a pas été mesurée sur le PC du propriétaire. La zone commerciale est venue ensuite (partie 27).

## 27. La zone commerciale de l'Âge IV (validée par le propriétaire le 27 décembre 2026, avec tous ses nombres)

La troisième zone de `docs/ARBRE_DES_AGES.md`, son monument, son pouvoir et ses commandes. Ce qui est marqué [PI] n'y était pas chiffré.

![Une rue commerçante](ages/commerce_rue.jpg)
![Une boutique](ages/commerce_boutique.jpg)
![La foire autour de la Grande Halle](ages/commerce_foire.jpg)
![Deux marchands attendent leur commande](ages/commerce_commandes.jpg)
![Les zones dans Gestion](ages/commerce_gestion.jpg)

**Ouvrir et tracer** : la zone s'ouvre à l'Âge IV dès que la Grande Halle est en service. On la trace comme les deux autres : outil Zones (V), puis un rectangle le long d'une route. Les boutiques y poussent seules ; les travailleurs sans ouvrage viennent les tenir, ou ceux que vous y envoyez d'un clic droit (partie 28).

| Boutique [PI] | |
|---|---|
| Prix | 100 bois, 60 pierre par parcelle, payés en traçant, un quart de moins avec Outils de construction ; 60 s de travaux |
| Qui l'habite | le marchand et sa famille, au-dessus : dix personnes, vingt avec les Techniques de construction, qui ajoutent un étage |
| Son métier | il tient sa boutique, debout près de sa porte. On ne le dirige plus. Il vit de ses ventes, sans salaire |
| Ses clients | les habitants des trois zones, chez la boutique la plus proche, à 60 m au plus ; quarante clients au plus |
| Ses ventes | une pièce par client et par jour. Votre part (10, 20 ou 30 %, réglée à la Grande Halle) va dans la caisse, le reste au marchand |
| Ce qu'elle apporte | une famille qui a une boutique tout près est aussi contente que près du marché ; elle y fait ses courses |
| Fermée | tant que personne ne s'y installe, si son marchand meurt ou s'il part donner un coup de main |
| Sans ouvrage | les travailleurs sans rien à faire en tiennent une pour quatre maisons ou fermes habitées |

| Commandes, à la Grande Halle | |
|---|---|
| Qui | un marchand de passage tous les deux jours environ, deux au plus en même temps [PI] |
| Quoi | 200 à 500 nourriture, bois ou pierre ; 10 à 30 biens ou livres, si on sait les faire [PI] |
| Prix | deux fois le prix ordinaire du marché ; la foire n'y change rien |
| Temps | il attend cinq jours, puis repart sans rien |
| Livrer | troisième page des ordres de la Grande Halle, « Commandes et foire » : un clic. Le cours du marché ne bouge pas |

| Foire, à la Grande Halle | |
|---|---|
| Durée | cinq jours, une fois tous les quinze jours |
| Ventes | deux fois plus de pièces, au marché comme dans les boutiques. Ce qu'on a acheté se revend sans ce gain : acheter pour revendre ne rapporte rien |
| Caravanes | une de chacune des trois cités connues vient. Chacune dépense en arrivant ce que rapporte un voyage chez elle, puis reste jusqu'à la fin [PI] |
| Autour | des étals sur les côtés de la halle et un mât à fanions s'il y a la place. Rien sur les routes ni dans les champs |

- Sans Grande Halle, plus de foire ni de marchands. Sans route, elle ne livre plus.
- Gestion : la zone a sa couleur, ses habitants, ses ventes par jour et son bouton pour la tracer. L'aide a une partie « Le commerce ».
- Corrigé en route, pour toutes les zones : leur liseré faisait un mur au pied des collines et sur les berges. Il suit maintenant le sol.
- Sauvegarde au format 15. Les parties d'avant se rouvrent ; à l'Âge IV, la zone s'y ouvre si la Grande Halle est en service.
- Fichiers : `bench/ages/age4.gd` (données), `commerce.gd` (clients, commandes, foire), `zones.gd` (zone et marchands), `dessin_foire.gd` (étals).
  Modèles : `outils/blender/ages/age04_commerce.py`. Essai : `outils/tests/test_commerce.gd`, en sept parties (textes, boutiques, ventes,
  commandes, foire, menus, garder).

Les contrats de l'Âge V sont dans la partie 35. Les rayons du Grand magasin, à l'Âge VI, sont dans la partie 41. **Pas encore là** : les autres sortes de boutiques et les fonctions du marché des Âges VII à XII. La fluidité n'a pas été mesurée sur le PC du propriétaire.

## 28. Des bâtiments collés, et des zones qui se bâtissent et se peuplent seules (demandés puis validés par le propriétaire le 27 décembre 2026, avec tous leurs réglages)

Quatre demandes du même jour : l'emplacement des bâtiments est carré ou rectangulaire ; ils touchent la route et se touchent entre eux ; les zones
marchent comme dans CITÉ, et les personnes sans ouvrage les peuplent et y travaillent d'elles-mêmes. Ce qui est marqué [PI] n'était pas dans la demande.

![Une rue où tout se touche](ages/colle_rue.jpg)
![Des fermes de l'Âge III des deux côtés d'une route](ages/colle_age3.jpg)

Les images plus anciennes de ce document, sauf celles des fermes, du quartier et de la rue commerçante, montrent encore des emplacements ronds et espacés.

**Le terrain et la route**

| | |
|---|---|
| Emplacement | carré à tous les âges, un rectangle de 10 m sur 6 pour les fermes [PI]. Le sol du bâtiment le remplit jusqu'aux quatre coins |
| Route | elle vient jusqu'au bord du terrain. La façade ou la clôture est au bord, sans herbe entre les deux |
| Voisins | les murs vont d'un voisin à l'autre. Une cour reste derrière la maison, close d'un mur, jamais entre deux maisons |
| Clôtures | branches à l'Âge I, torchis et chaume à l'Âge II, enduit et tuiles à l'Âge III, moellons et tuiles à l'Âge IV [PI] |
| Poser à la main | le bâtiment se cale contre la route et contre le voisin, tourné vers la route |
| Y travailler | les personnes s'arrêtent devant la façade, au bord du terrain. Le terrain entier est occupé : on n'y passe plus, sauf sous les deux passages couverts d'une ferme, qui mènent au champ |
| Ce qu'on voit | cadre carré autour d'un bâtiment choisi et pour l'ordre donné ; un anneau pour une personne, un arbre ou un simple déplacement |

- Les grands centres (grande tente, maison communautaire, centre et bâtiment administratifs) gardent leur place ouverte autour d'eux : seul leur sol va au bord.
- Les huttes et le grenier de l'Âge I restent ronds ; leur emplacement est carré.
- Le château fort avait huit côtés. Son enceinte est maintenant carrée, avec ses six tours, son châtelet et son donjon [PI].
- Un vide reste possible quand il est plus étroit qu'une parcelle : au coude d'une route, au bord de l'eau, contre un ancien bâtiment.
- Ce qui a été posé en biais dans une ancienne partie se redresse à l'ouverture. Deux anciens bâtiments voisins peuvent garder l'écart qu'ils avaient.

**Les zones**

| | Dans CITÉ | Dans Age Of Serenity |
|---|---|---|
| Tracer | on peint une zone le long d'une route | pareil ; la zone se paie en la traçant, au prix du bâtiment pour chaque parcelle de terrain nu [PI] |
| Bâtir | des bâtiments du type de la zone apparaissent seuls | pareil ; un toutes les 10 secondes dans chaque zone, sur une parcelle tirée au sort (demandé le 30 décembre 2026, « comme dans TheoTown », à valider) |
| Habiter | les gens arrivent d'eux-mêmes | les personnes sans ouvrage s'y installent d'elles-mêmes. Vous pouvez aussi en choisir, puis clic droit sur un bâtiment vide ou dans la zone |

- Une personne barrée, au-dessus d'un bâtiment, dit qu'il attend quelqu'un.
- Un travailleur part s'installer après une minute sans rien à faire, vers le bâtiment vide le plus proche dans la zone qui a le plus besoin de monde :
  une ferme habitée pour deux maisons, une boutique pour quatre maisons ou fermes [PI]. Il en reste toujours 8 à diriger ; un ordre donné avant l'arrivée l'arrête.
  Les combattants restent à leur poste.
- Une ferme sans paysan ne produit pas, une boutique sans marchand ne vend pas, une maison sans habitant n'attire aucune famille.
- Les arbres de la parcelle sont abattus quand le bâtiment sort de terre. La pierre et les baies se récoltent d'abord ; la place les attend [PI].
- Démolir un bâtiment retire la zone sous lui : rien n'y repousse [PI]. Effacer une zone laisse ce qui est bâti.
- Un ordre « s'installer » donné dans une ancienne partie est annulé à l'ouverture, et ses matériaux sont rendus.

Fichiers : `bench/ages/village.gd` (terrain, façade, calage), `routes.gd`, `dessin_routes.gd`, `dessin.gd`, `monde.gd`, `gens.gd`, `zones.gd`, `commandes.gd`,
`plan_camp.gd`. Modèles : `outils/blender/ages/colle.py` amène chaque bâtiment aux bords de son terrain ; les maisons, fermes et boutiques sont redessinées à cette
largeur dans leurs propres fichiers. Essais : `outils/tests/test_terrains.gd`, en trois parties (modeles, jeu, colle), et les parties « pousser » et « seuls » de `test_zones.gd`.

**À savoir** : une route fait 2 m de large. Entre deux rangées de maisons à étage de l'Âge IV, la chaussée se voit mal quand la vue est en travers de la rue.

**Pas encore là** : la fluidité n'a pas été mesurée sur le PC du propriétaire.

## 29. Plus aucun objectif de population (demandé par le propriétaire le 27 décembre 2026)

Le nombre d'habitants n'ouvre plus rien : ni un âge, ni une zone, ni une évolution, ni un bâtiment.

![Douze personnes, et tout est prêt pour l'Âge III](ages/age3_conditions.jpg)
![Les conditions de l'Âge IV](ages/population_age4.jpg)

| | Avant | Maintenant |
|---|---|---|
| Passer à l'Âge III | 300 habitants, en plus du reste | trois conditions, et deux des quatre savoirs au choix |
| Passer à l'Âge IV | 1 000 habitants, en plus du reste | trois conditions, deux des quatre autres au choix, et la crise |
| Zone résidentielle | 600 habitants | l'Architecture en pierre et le centre administratif en service |
| Âges V à XII, dans l'arbre | de 2 000 à 25 000 habitants | rien |
| Zones d'un nouveau monde, dans l'arbre | de 30 à 350 habitants | le monument de la zone en service |
| Victoire Démographie, dans l'arbre | 50 000 habitants | retirée : il reste sept façons de gagner |

- Aucune évolution et aucun bâtiment des quatre premiers âges ne demandait d'habitants.
- Une recherche de passage ne s'arrête plus quand des habitants partent.
- Ce qui suit la taille du village n'est pas un objectif et reste : la réserve de 30 jours et la crise se calculent sur ceux qui sont là. À l'Âge I, il faut toujours
  un logement pour chacun. Les limites restent aussi : 60 personnes au plus à l'Âge I, 320 ensuite, sans compter les familles installées et les villages.
- Une petite cité passe donc plus vite, et sa crise lui coûte moins cher.
- Les parties enregistrées se rouvrent telles quelles ; ce qui n'attendait plus que des habitants est aussitôt possible.
- L'ancienne ville de CITÉ, que seule une vieille sauvegarde ouvre encore, garde ses paliers.

Fichiers : `bench/ages/village.gd` (conditions), `zones.gd`, `age3.gd`, `age4.gd`, `chiffres_camp.gd`. L'arbre : `outils/arbres/donnees.py` et `generer.py`, remis
d'accord avec les règles des zones de la partie 28, qui n'étaient écrites que dans le document. Essais : `test_age3.gd`, `test_age4.gd`, `test_zones.gd`, `test_commerce.gd`.

## 30. L'environnement de test (demandé par le propriétaire le 27 décembre 2026)

Pour essayer sans jouer des heures : une ville toute prête à chaque âge, le temps accéléré, les événements à la demande, et les essais automatiques à portée d'un bouton.

![Choisir l'âge et la situation](ages/essai_choix.jpg)
![Le panneau dans la ville](ages/essai_panneau.jpg)

**Ouvrir** : bouton « Environnement de test » en bas à droite de l'accueil, ou F9. On choisit l'âge, de I à IV, et la situation. La carte est toujours la même.

| Situation | La ville à l'ouverture |
|---|---|
| Début de l'âge | l'âge vient de s'ouvrir ; tout reste à faire |
| Ville complète | toutes les évolutions, chaque bâtiment, les zones habitées, des soldats dès l'Âge III |
| Prêt à passer | la ville complète, et tout ce que demande l'âge suivant. Pas au dernier âge |

La seconde image vient d'une machine sans carte graphique : d'où son « 1 img/s ».

La ville a son propre fichier : les vraies parties ne sont ni lues ni modifiées. « Reprendre le dernier essai » la rouvre.

**Le panneau**, à droite de l'écran ; F9 le cache et le remontre. Il n'existe pas dans une vraie partie.

| Partie | Ce qu'on y fait |
|---|---|
| Temps | de ×1 à ×40, + 1 jour, + 5 jours. Le calcul ne prend qu'une part de chaque image ; quand l'ordinateur ne suit pas, le panneau dit la vitesse tenue |
| D'un coup | Bâtir et Rechercher finissent tout de suite ; Réserve pleine : rien ne manque jamais |
| Ville | tout bâtir, remplir la réserve |
| Provoquer | raid, grand raid, les trois crises de l'Âge III, foire, commande d'un marchand, cinq personnes ou six soldats de plus. Un bouton éteint dit pourquoi |
| Âge | passer au suivant sans condition ni recherche |
| Contrôler la ville | neuf contrôles : erreurs du jeu, réserves négatives, personnes hors de la carte ou dans l'eau, habitants sans maison, bâtiments l'un sur l'autre, dans l'eau ou sans route, enregistrement |
| Parcours automatique | la ville se bâtit, vit un jour, subit un raid, se contrôle et passe à l'âge suivant, jusqu'au dernier |
| Copier le rapport | l'âge, la ville, la vitesse de l'image, les contrôles et les erreurs, à coller dans un message. Ni nom ni dossier de l'ordinateur |
| Rouvrir | enregistre, rouvre la même ville et compare |

**Les essais automatiques** : « Tout vérifier », dans la même fenêtre, lance tous les essais du projet, sans image, quatre à la fois au plus. Le jeu reste ouvert, les
échecs s'affichent, « Copier les résultats » les met dans le presse-papiers. Ce bouton n'existe que quand le jeu est lancé depuis le projet : les essais ne sont pas dans le jeu exporté.
Sans ouvrir le jeu : `godot --headless --path . -s res://outils/tests/lancer_serie.gd`, avec après `--` les essais voulus (`test_zones`, `"test_age4 raid"`).

**Dans une vraie ville** : `Échap > Outils de test > Mode test en jeu réel` mesure les performances à la vitesse choisie et les chargements de nouvelle partie/sauvegarde. Arrêter la mesure écrit un rapport dans `user://tests_reels/`. Le panneau peut aussi déclencher un incendie, un malaise, un accident ou un cambriolage ; ce sont des événements normaux avec leurs conséquences, pas une copie de la ville.

| Mesuré ici, 4 processeurs, sans carte graphique | Avant | Maintenant |
|---|---|---|
| Les onze parties de l'essai de l'Âge IV | 76 s | 40 s |
| Du début de l'Âge I à la fin de l'Âge IV, en jouant tout seul | impossible | 25 s |
| La série entière, 3 602 vérifications | jamais lancée d'un seul tenant | 8 min 10 s, aucun échec |

- Ce qui prenait le temps : ouvrir le jeu et attendre les écrans. Les parties d'un même essai se suivent maintenant dans un seul lancement, les fondus et les écrans de passage vont vingt
  fois plus vite, et les lancements les plus longs partent d'abord. Aucune vérification n'a été retirée.

Fichiers : `bench/ages/essai.gd` (règles), `essai_panneau.gd` (panneau), `bench/ui/essais.gd` (fenêtre), `outils/tests/serie.gd` et `lancer_serie.gd` (série).
Essai : `outils/tests/test_environnement.gd`, en six parties (situations, outils, controles, fenetre, panneau, parcours).

Les Âges VI et VII s'y sont ajoutés depuis. **Pas encore là** : les Âges VIII à XII. La durée de la série et la fluidité n'ont pas été mesurées sur le PC du propriétaire.

## 31. Le passage à l'Âge V (validé par le propriétaire le 28 décembre 2026)

Les conditions, la recherche, les trois monuments et la transformation rue par rue sont ceux que le propriétaire a validés (`docs/ARBRE_DES_AGES.md`).
Ce qui suit marqué [PI] n'y était pas chiffré.

![La ville de l'Âge V](ages/age5_ville.jpg)
![L'hôtel de ville](ages/age5_hotel.jpg)
![La Bourse](ages/age5_bourse.jpg)
![Une rue de fermes refaite](ages/age5_fermes.jpg)
![Les habits de la Renaissance](ages/age5_gens.jpg)
![Ce que l'Âge V demande](ages/age5_conditions.jpg)
![Une fenêtre dit ce qui a changé](ages/age5_annonce.jpg)
![L'accueil à l'Âge V](ages/age5_accueil.jpg)

| Condition | Remplie quand |
|---|---|
| Savoirs de la ville | Artisanat urbain, Réseaux marchands et Métallurgie connus |
| Monuments | la Grande Halle et le bâtiment administratif en service |
| Commerce | sur les 5 derniers jours [PI], celui-ci compris, il est entré plus de pièces qu'il n'en est sorti |
| Deux au choix sur quatre | Imprimerie ; Navigation et un chantier naval en service ; Poudre et artillerie ; un moulin en service |

La recherche se lance au bâtiment administratif : 1 200 bois, 800 pièces, 4 jours, un quart de moins avec l'Écriture, et moins encore avec l'Imprimerie. Ni crise,
ni nombre d'habitants à atteindre. Si une condition se perd en route, la recherche attend et dit laquelle.

- **Ce que compte le commerce** : les ventes et les achats au marché, les commandes livrées, les caravanes et les navires rentrés, votre part des boutiques. Bâtir, former ou
  chercher n'y entre pas. Le compte se lit dans la condition elle-même : « + 21 pièces ».

| Ce qui change à l'Âge V | |
|---|---|
| Le bâtiment administratif | devient l'hôtel de ville, au même endroit |
| Le grenier, ou le moulin | devient la Ferme royale : même réserve, même mouture, Grande moisson |
| La Grande Halle | devient la Bourse : achats, ventes, caravanes, commandes et foires comme avant |
| La ville | se refait rue par rue, comme à l'Âge IV : 5 pierres par maison, charpente, pause d'un clic sur le bandeau. Fermes, maisons, boutiques |
| Une rue déjà payée quand l'âge passe | est remboursée, puis refaite directement dans les matières de l'Âge V |
| Les habitants | gardent maison et travail ; leurs descendants portent un prénom et des habits de la Renaissance |

- Tout le reste demeure : réserves, bâtiments, routes, zones, évolutions, soldats. Les évolutions des âges d'avant se cherchent encore.
- L'accueil prend le décor de la Renaissance de la maquette du propriétaire : la table du cartographe, un port par choix, une gravure sous la loupe, le port au crépuscule.
- L'environnement de test propose l'Âge V, et l'Âge IV y gagne « Prêt à passer ».
- Sauvegarde au format 16. Une ville d'avant se rouvre à l'Âge IV, ses maisons comme elle les avait, ses comptes à zéro.

**Corrigé en chemin, pour tous les âges**

- Les pierres, les tuiles et les bois des bâtiments grésillaient de loin : leurs 244 images n'avaient pas de versions réduites. Elles en ont. Cela prend un tiers de mémoire
  de plus pour ces images ; l'effet sur la carte graphique du propriétaire n'est pas mesuré.
- Gestion : les longues phrases des conditions étaient coupées au bord ; elles passent à la ligne.
- Gestion : les soldats au repos étaient comptés parmi les personnes sans ouvrage sur la carte et sous « Où elles attendent » ; ils ne le sont plus.

Fichiers : `bench/ages/age5.gd` (nombres), `village.gd`, `commerce.gd` (comptes), `rues.gd`, `passage.gd`, `corps.gd`. Modèles : `outils/blender/ages/age05_ville.py`. Accueil :
`bench/accueil/ages/decor_05.gd`. Essai : `outils/tests/test_age5.gd`, en huit parties (texte, conditions, comptes, passer, rues, ecran, garder, accueil).

Vérifié ici, sans carte graphique : la série entière, 3 761 contrôles, sans échec, en 8 min 56 s ; 57 défauts mis exprès dans des copies, tous vus par le nouvel essai.

Les évolutions et les bâtiments de l'Âge V sont dans la partie 32. La ville d'essai a été bâtie par un programme : personne n'a encore joué cet âge à la main du début à la fin.

## 32. La ville de l'Âge V (validée par le propriétaire le 28 décembre 2026, avec tous ses nombres)

Les douze évolutions civiles et les bâtiments civils de `docs/ARBRE_DES_AGES.md` : noms, lieux, demandes, tailles et effets sont ceux du document. Ce qui est marqué [PI] n'y était pas
chiffré.

![La ville](ages/ville5_large.jpg)
![La Manufacture royale](ages/ville5_manufacture.jpg)
![La manufacture de tissus](ages/ville5_tissus.jpg)
![Navires et galions au Grand arsenal naval](ages/ville5_galions.jpg)
![Les immeubles de brique](ages/ville5_immeubles.jpg)
![La banque et ce qu'elle prête](ages/ville5_banque.jpg)
![L'explorateur part à cheval](ages/ville5_explorateur.jpg)
![Un gisement de charbon](ages/ville5_charbon.jpg)
![L'arbre des évolutions](ages/ville5_arbre.jpg)

| Évolution | Où | Demande | Prix | Ce qu'elle change |
|---|---|---|---|---|
| Sciences | hôtel de ville | rien | 600 pièces, 300 fer | la forge devient Fonderie royale : deux fois plus de fer ; le charbon est marqué sur la carte |
| Mécanismes | hôtel de ville | rien | 600 pièces, 300 fer | les ateliers produisent moitié plus |
| Production manufacturière | hôtel de ville | rien | 1 200 pièces, 600 fer | la manufacture de tissus ; avec les Mécanismes, l'atelier devient Manufacture royale : 10 ouvriers font comme 20 artisans |
| Rotation des cultures | hôtel de ville | rien | 600 pièces, 300 fer | récolte + 25 % ; une ferme suffit pour trois maisons au lieu de deux [PI] |
| Cartographie | hôtel de ville | rien | 600 pièces, 300 fer | l'explorateur |
| Construction navale | Grand arsenal naval | Cartographie, Navigation de l'Âge IV | 1 200 pièces, 600 fer | le galion |
| Métiers à tisser améliorés | manufacture de tissus | rien | 600 pièces, 300 fer | deux fois plus de tissus |
| Administration | hôtel de ville | rien | 600 pièces, 300 fer | l'intendance ; dans chaque zone, 3 chantiers et 3 rues à la fois au lieu d'un |
| Fiscalité | intendance | Lois et fiscalité | 600 pièces, 300 fer | impôts + 50 % |
| Banque et crédit | banque | rien | 600 pièces, 300 fer | l'emprunt |
| Navigation | Grand arsenal naval | Navigation de l'Âge IV | 300 pièces, 150 fer | navires et galions 50 % plus rapides |
| Immeubles de brique | hôtel de ville | rien | 600 pièces, 300 fer | un étage de brique : moitié plus d'habitants par maison |

| Bâtiment | Prix [PI] | Ce qu'il fait |
|---|---|---|
| Fonderie royale | ne se bâtit pas | la forge le devient avec les Sciences, au même endroit, avec ses recherches |
| Manufacture royale | ne se bâtit pas, ou 300 bois, 300 fer | l'atelier le devient avec les Mécanismes et la Production manufacturière ; dix places, à l'intérieur ; garde 400 biens de plus [PI] |
| Manufacture de tissus | 300 bois, 250 fer | dix places ; un tissu pour 10 de nourriture (le lin et la laine) [PI], vendu 4 fois plus cher |
| Grand arsenal naval | ne se bâtit pas, ou 400 bois, 250 fer | le chantier naval le devient dès l'Âge V ; deux navires et deux galions au plus [PI] |
| Intendance | 200 bois, 350 fer | perçoit l'impôt comme un bâtiment civique ; quatre intendants |
| Banque | 150 bois, 400 fer | prête des pièces ; quatre banquiers |

- **Le fer** : à l'Âge V, le compteur de pierre devient celui du fer, comme le dit l'arbre. Votre pierre devient autant de fer, les rochers deviennent des affleurements de minerai, et tout ce
  qui coûtait de la pierre coûte du fer.
- **Le charbon** [PI] : jusqu'à trois gisements, de 60 à 260 m du centre, toujours les mêmes sur une carte. Une terre sur cinq n'en a pas : ce sera le rôle des contrats de la Bourse. On ne bâtit
  pas dessus ; il attend les mines de l'Âge VI.
- **L'explorateur** [PI] : 200 nourriture et 150 pièces, à l'hôtel de ville. Il part à cheval et revient avec une région : Valdora, puis Merakis, puis Iskande. Un seul à la fois.
- **Le galion** [PI] : 800 bois et 600 pièces. Il ne va que dans un port trouvé par l'explorateur, à 4, 6 ou 8 jours de mer, et rapporte trois fois ce qu'un navire marchand y gagnerait : 4 500
  pièces à Valdora avec les Réseaux marchands. Ses trois mâts se couchent sous les ponts.
- **L'emprunt** [PI] : trois mois de revenus, soit trois jours de jeu d'impôt et de commerce, 300 pièces au moins. Il se rend tout seul en six jours, un dixième en plus. Si la caisse est vide, le
  reste attend : jamais de réserve négative. Un seul emprunt à la fois.
- **Les immeubles** : les fermes n'en ont pas [PI]. Une maison loge 45 personnes au lieu de 30. Aucune maison ne brûle encore dans le jeu : la moitié de l'effet qui parle d'incendie n'a donc rien à
  empêcher pour l'instant, et la note de l'évolution le dit.
- Le menu « Bâtir » a une page de plus, « Manufactures et finances ». L'arbre commence par l'Âge V, Gestion compte 73 évolutions, l'aide explique l'explorateur, les galions et l'emprunt.
- L'environnement de test bâtit la ville complète de l'Âge V, et peut faire découvrir une région à la demande.
- Sauvegarde au format 17. Une ville d'avant se rouvre sans charbon, sans région et sans emprunt.

**Corrigé en chemin**

- Deux navires au même quai se chevauchaient, dès l'Âge IV. Chacun a maintenant sa place, à 5 m au moins des autres.
- Un artisan perdait un peu de temps après chaque objet fini : ce reste compte maintenant pour le suivant.
- « Hors du territoire » parlait du centre administratif à tous les âges ; le message nomme maintenant le bâtiment de l'âge.
- Les menus ne proposent plus rien d'un âge à venir : au chantier naval de l'Âge IV, les galions seraient apparus grisés.

Fichiers : `bench/ages/age5.gd` (nombres), `royaume.gd` (charbon, régions, emprunt), `village.gd`, `cite.gd`, `gens.gd`, `rues.gd`, `zones.gd`, `monde.gd` (règles), `dessin.gd`, `corps.gd`, `ordres.gd`,
`hud.gd`, `arbre.gd`, `gestion_camp.gd`, `plan_camp.gd`, `passage.gd`, `fenetres.gd` (écran). Modèles : `outils/blender/ages/age05_batir.py`. Essai : `outils/tests/test_ville5.gd`, en huit parties
(donnees, fer, ateliers, mers, tresor, immeubles, menus, sauver).

Vérifié ici, sans carte graphique : la série entière, 3 901 contrôles, sans échec, en 9 min 18 s ; 72 défauts mis exprès dans des copies, 70 vus au premier passage, tous vus après avoir durci deux
contrôles. Pas mesuré : la fluidité sur le PC du propriétaire. La ville d'essai a été bâtie par un programme : personne n'a encore joué cet âge à la main du début à la fin.

L'armée de l'Âge V est venue ensuite (partie 33).

## 33. L'armée de l'Âge V (validée par le propriétaire le 28 décembre 2026, avec tous ses nombres)

Les trois dernières évolutions, la manufacture d'armes, la fonderie d'artillerie et la forteresse de `docs/ARBRE_DES_AGES.md`. Ce qui est marqué [PI] n'y était pas chiffré : ce sont mes
propositions.

![La forteresse bastionnée](ages/armee5_forteresse.jpg)
![La manufacture d'armes](ages/armee5_manufacture.jpg)
![La fonderie d'artillerie](ages/armee5_fonderie.jpg)
![Les soldats](ages/armee5_soldats.jpg)
![Un tir de mousquets](ages/armee5_tir.jpg)
![Des pillards et leurs canons](ages/armee5_canons.jpg)
![Leur fort et ses bastions](ages/armee5_fort.jpg)
![Vos canons devant leur fort](ages/armee5_assaut.jpg)
![La forteresse en ruine](ages/armee5_ruine.jpg)

| Évolution | Où | Demande | Prix | Ce qu'elle change |
|---|---|---|---|---|
| Armes à feu | manufacture d'armes | Poudre et artillerie | 600 pièces, 300 fer | ouvre le mousquetaire |
| Artillerie | fonderie d'artillerie | Poudre et artillerie | 600 pièces, 300 fer | ouvre le canon mobile |
| Fortification bastionnée | hôtel de ville | Artillerie | 1 200 pièces, 600 fer | le château fort devient forteresse : un boulet y fait trois fois moins de dégâts |

| Bâtiment | Demande | Prix [PI] | Ce qu'il fait |
|---|---|---|---|
| Manufacture d'armes | Production manufacturière | 300 bois, 300 fer | on y forme les mousquetaires ; six armuriers [PI] |
| Fonderie d'artillerie | Sciences | ne se bâtit pas, ou 300 bois, 350 fer | l'arsenal le devient, au même endroit ; on y forme bombardes et canons |
| Forteresse bastionnée | Fortification bastionnée | ne se bâtit pas, ou 300 bois, 1 000 fer | le château fort le devient, au même endroit ; mêmes tirs, mêmes 50 places à l'abri |

| Soldat [PI] | Prix | Temps | Points de vie | Coup | Marche | Rôle |
|---|---|---|---|---|---|---|
| Mousquetaire | 80 nourriture, 20 fer, 60 pièces | 30 s | 40 | 12 toutes les 2,2 s, à 26 m ; 24 sur une armure | normale | deux fois les dégâts d'un arbalétrier, comme le dit l'arbre |
| Canon mobile | 150 bois, 150 fer, 200 pièces | 75 s | 120 | 200 toutes les 5 s contre un mur, à 40 m | normale | la force d'une bombarde, deux fois plus rapide ; il ne frappe que les murs |

La portée est donnée avec les évolutions d'armes de l'Âge I. Les Protections de l'Âge IV servent aussi au mousquetaire : elles lui donnent une cuirasse.

| Les pillards à l'Âge V [PI] | |
|---|---|
| Leur fort | il reçoit des bastions au moment du passage, au même endroit, même si la cité l'avait détruit. Un raid ne vient pas avant quatre jours |
| Les bastions | ils arrêtent les deux tiers d'un boulet, et toujours les trois quarts des autres coups |
| Les gardes | douze, en armure et en morion. Leurs arquebuses tirent deux fois moins souvent que leurs arcs, et frappent deux fois plus fort |
| Les raids | un canon pour huit pillards, au moins un. L'alerte dit combien |
| Leurs canons | ils s'arrêtent à 50 m du château, plus loin que ses tireurs ne portent (45 m), et tirent un boulet toutes les 5 s. Sans château debout, le canonnier va piller comme les autres |
| Devant un rempart fermé | ils le percent de loin |
| Votre château | 3 000 points de vie : quinze boulets. Une forteresse en supporte quarante-cinq. S'il tient, il est relevé à la fin du raid |
| En ruine | ceux qui s'abritaient sont dehors, les soldats en cours de formation sont remboursés, il ne sert plus. On finit de le rebâtir comme un chantier à moitié fait, sans rien repayer |

Assauts simulés contre le fort à bastions, deux tirages chacun : ce sont des ordres de grandeur, pas une partie jouée.

| Armée | Résultat |
|---|---|
| 20 fantassins lourds, sans canon | tous morts en 172 s ; une seconde vague de 20 finit le travail en 86 s |
| 20 fantassins lourds et 2 bombardes | gagné en 92 s, 1 ou 2 morts |
| 8 fantassins lourds, 12 mousquetaires et 2 canons | gagné en 76 s, aucun ou 1 mort |
| 20 mousquetaires et 3 canons | gagné en 64 s, 1 ou 2 morts |
| 20 arbalétriers et 3 canons | gagné en 64 s, 2 ou 3 morts |
| 12 chevaliers et 3 canons | gagné en 56 s, aucun mort |
| 10 fantassins lourds, 5 chevaliers, 5 mousquetaires, 3 canons | gagné en 58 s, aucun mort |

Raids simulés, la défense partant cinq secondes après le premier boulet :

| Raid | Défense | Le château |
|---|---|---|
| 8 pillards, 1 canon | personne | tombe |
| 16 pillards, 2 canons | personne | tombe, même en forteresse |
| 16 pillards, 2 canons | 8 mousquetaires | garde 2 400 points sur 3 000 ; 2 800 en forteresse |
| 16 pillards, 2 canons | 8 arbalétriers | garde 2 400 points sur 3 000 |
| 16 pillards, 2 canons | 6 chevaliers | garde 2 800 points sur 3 000 |
| 24 pillards, 3 canons | 12 mousquetaires | la forteresse garde 2 800 points sur 3 000 |

- Un canon a deux grandes roues : il roule, recule tout entier quand il tire, et son servant le pousse puis tient le boutefeu. Chaque coup de mousquet laisse sa fumée.
- Le mousquetaire porte un feutre à plume et une bandoulière de charges, même sur la cuirasse. À l'Âge V, la cuirasse et le morion remplacent les mailles, et les pillards ont laissé leurs peaux
  de bêtes.
- L'arbre a une branche « Armes » de plus, Gestion compte 76 évolutions, l'aide et la fenêtre du passage expliquent les canons des pillards.
- Sauvegarde au format 18. Une ville d'avant se rouvre ; à l'Âge V, un message y annonce les bastions.

**Corrigé en chemin**

- Un canonnier qui n'avait plus de château à viser restait devant l'hôtel de ville sans rien faire, et le raid ne finissait jamais. Il va maintenant piller, puis repart.
- Plusieurs canons ou bombardes qui visaient le même mur se mettaient l'un dans l'autre, dès l'Âge IV. Ils se rangent maintenant côte à côte.

Fichiers : `bench/ages/age5.gd` (nombres), `combat.gd` (canons des pillards, balles), `repaire.gd` (bastions), `chateau.gd` (forteresse, ruine), `village.gd`, `camp.gd`, `sauvegarde.gd` (règles),
`corps.gd`, `dessin.gd`, `dessin_armee.gd`, `commandes.gd`, `hud.gd`, `fenetres.gd`, `passage.gd`, `gens.gd` (écran). Modèles : `outils/blender/ages/age05_armee.py`. Essai :
`outils/tests/test_armee5.gd`, en huit parties (papiers, ateliers, mousquet, bastions, siege, canons, vue, reprendre).

Vérifié ici, sans carte graphique : la série entière, 4 054 contrôles, sans échec, en 9 min 31 s ; 65 défauts mis exprès dans des copies, 63 vus au premier passage. Pour les deux autres, un
contrôle trop facile a été durci, et deux lignes de dessin inutiles ont été retirées, leur défaut étant remplacé par un autre : tous sont vus. Non vérifié : la fluidité sur votre PC, et une partie
jouée à la main du début à la fin de l'âge.

La zone industrielle et sa Grande commande sont dans la partie 34, les contrats de la Bourse dans la partie 35. Le passage à l'Âge VI est dans la partie 38.

## 34. La zone industrielle de l'Âge V (validée par le propriétaire le 28 décembre 2026, avec tous ses nombres)

La quatrième zone de `docs/ARBRE_DES_AGES.md`, son monument, la Manufacture royale, et son pouvoir, la Grande commande. Ce qui est marqué [PI] n'y était pas chiffré : ce sont mes propositions, acceptées telles quelles.

![Une rue de fabriques](ages/industrie5_rue.jpg)
![Les fabriques et leur fumée](ages/industrie5_fumee.jpg)
![La Manufacture royale et la Grande commande](ages/industrie5_commande.jpg)
![La fiche d'une fabrique](ages/industrie5_fabrique.jpg)
![Les quatre zones de la cité](ages/industrie5_zones.jpg)

**Ouvrir et tracer** : la zone s'ouvre quand Mécanismes et Production manufacturière sont connues et que la Manufacture royale est en service. On la trace comme les trois autres : outil Zones (V), puis un rectangle le long d'une route. Les fabriques y poussent seules, collées à la route et l'une contre l'autre.

| Fabrique [PI] | |
|---|---|
| Prix | 150 bois, 150 fer par parcelle, payés en traçant, un quart de moins avec Outils de construction ; 80 s de travaux |
| Terrain | 10 × 10 m, deux formes, une cour de travail devant l'atelier |
| Qui l'habite | un maître et sa famille, au-dessus de l'atelier : dix personnes au plus, quinze avec un aqueduc |
| Qui y travaille | le maître et deux ouvriers. Les ouvriers habitent les autres zones et touchent un salaire ; ils viennent seuls, en marchant |
| Ce qu'elle fait | des biens à vendre, les mêmes que ceux des artisans : 12 par personne et par jour avec Mécanismes, 36 pour une équipe au complet |
| Ses matières | 5 bois et 5 fer par bien, pris dans votre réserve et payés à la caisse au prix normal du marché. Une équipe au complet prend donc 180 bois et 180 fer par jour, et paie 72 pièces |
| Votre part | 10, 20 ou 30 % des biens, la même que pour les autres zones. Elle va dans la réserve ; si la réserve est pleine, elle est vendue pour vous |
| Le reste | le maître le vend et en vit, sans salaire |
| Ce qu'elle vous laisse | elle s'arrête quand il ne reste que 1 000 bois ou 1 000 fer. Réglable à la Manufacture royale : 300, 1 000 ou 3 000 |
| Sans ouvrage | les travailleurs sans rien à faire en tiennent une pour quatre maisons ou fermes habitées. Vous pouvez aussi y envoyer quelqu'un d'un clic droit |
| Sans maître | elle est fermée : ses ouvriers cherchent un autre métier |

| Grande commande, à la Manufacture royale | |
|---|---|
| Durée | cinq jours, une fois tous les quinze jours, comme le dit l'arbre |
| Effet | tout ce qui se fabrique va deux fois plus vite : poteries, tissus, biens et livres, dans vos ateliers comme dans les fabriques |
| Son prix | aucune pièce, mais deux fois plus de matières utilisées par jour, puisque chaque objet garde les siennes |
| Sans la Manufacture | pas de Grande commande. Une fois lancée, elle va au bout |

- Une fabrique au travail fume : une fumée grise sort de ses cheminées. Elle s'arrête la nuit, sans personne ou sans matières.
- Les fiches disent tout : ce que la fabrique fait par jour, ce qui lui manque, les biens faits aujourd'hui et hier, votre part.
- Gestion et le plan de la cité ont la quatrième zone, en violet, pour qu'on la distingue des trois autres. L'aide a une partie « L'industrie ».
- L'environnement de test prépare des fabriques habitées dans les villes de l'Âge V, et lance une Grande commande à la demande.
- Sauvegarde au format 19. Une ville d'avant se rouvre ; à l'Âge V, la zone s'y ouvre dès que ses conditions sont remplies.

**Corrigé en chemin**

- Les fiches écrivaient « 1 personnes », « 1 contents ». Elles accordent maintenant.
- L'environnement de test cherchait les parcelles jusqu'à 60 m et les traçait jusqu'à 34 m : une zone pouvait y rester vide. Les deux distances sont les mêmes.

Fichiers : `bench/ages/age5.gd` (nombres et textes), `industrie.gd` (matières, part, Grande commande), `zones.gd` (zone, maîtres et ouvriers), `village.gd`, `gens.gd`, `sauvegarde.gd` (règles), `dessin_industrie.gd` (fumée),
`hud.gd`, `ordres.gd`, `commandes.gd`, `fenetres.gd`, `gestion_camp.gd`, `essai.gd` (écran). Modèles : `outils/blender/ages/age05_industrie.py`. Essai : `outils/tests/test_industrie.gd`, en sept parties (papiers,
ouverture, equipe, matieres, commande, fiches, retour).

Vérifié ici, sans carte graphique : la série entière, 4 171 contrôles, sans échec, en 9 min 49 s ; 68 défauts mis exprès dans des copies, 67 vus au premier passage. Pour le dernier, un contrôle trop facile a été
durci : tous sont vus. Non vérifié : la fluidité sur votre PC, avec les fumées en plus, et une partie jouée à la main du début à la fin de l'âge.

Les contrats de la Bourse sont dans la partie 35, les paysans en trop dans la partie 36. Le passage à l'Âge VI est dans la partie 38.

## 35. Les contrats de la Bourse (validés par le propriétaire le 28 décembre 2026, avec tous leurs nombres)

La fonction du marché à l'Âge V dans `docs/ARBRE_DES_AGES.md` : « une livraison chaque jour, à prix fixe : ce que votre terre n'a pas arrive quand même ». Ce qui est marqué [PI] n'y était pas : ce sont mes propositions.

![Un convoi de charbon arrive à la Bourse](ages/bourse5_convoi.jpg)
![Les contrats, à la Bourse](ages/bourse5_contrats.jpg)
![Un convoi de fer](ages/bourse5_fer.jpg)
![Le charbon dans Gestion](ages/bourse5_gestion.jpg)

**Signer** : choisir la Bourse, puis la page « Contrats de livraison » du cadran. Un clic signe, un second clic rompt.

| Ce que dit l'arbre | |
|---|---|
| Où | à la Bourse, à partir de l'Âge V |
| Livraison | une par jour, sans rien refaire |
| Prix | fixe : une fois et demie le prix normal, quel que soit le cours du jour |
| Charbon | un contrat de charbon vaut un gisement pour une terre qui n'en a pas |

| Mes propositions [PI] | |
|---|---|
| Matières | nourriture, bois, fer et charbon ; un contrat par matière, donc quatre à la fois au plus |
| Un convoi | 200 de la matière, contre 60 pièces payées à la livraison ; rien à la signature |
| Le charbon | son contrat demande Sciences, l'évolution qui le fait connaître. Il s'ajoute à la réserve et ne sert à rien avant les mines de l'Âge VI |
| Le trajet | deux chariots chargés arrivent du bord de la carte, toujours du même côté pour une matière, déchargent 8 s devant la Bourse et repartent vides |
| Pas assez de pièces, réserve de nourriture pleine, Bourse sans route | le convoi repart avec son chargement, vous ne payez rien, et le contrat continue le lendemain |
| Rompre | sans frais et tout de suite : les convois en route font demi-tour. Signer de nouveau le même jour ne fait pas venir un second convoi |
| Bourse démolie | tous les contrats s'arrêtent |
| Revendre | ce qui vient d'un contrat se vend au prix du marché, sans le gain des Réseaux marchands ni de la foire, comme un lot acheté. Cela dure cinq jours après la dernière livraison, même si le contrat est rompu. Sinon, 100 bois payés 30 pièces par contrat se revendaient 43 pièces pendant une foire |

- On voit ce qui arrive : du charbon en blocs avec une pelle, des troncs, des lingots et des barres de fer, des sacs de nourriture. À la livraison, « + 200 » monte au-dessus du convoi et « − 60 » au-dessus de la Bourse.
- La fiche de la Bourse donne la liste des contrats et leur coût par jour. Chaque case du cadran dit où en est son convoi.
- Gestion a un compteur de charbon dès qu'il y en a ; un clic dessus mène à la Bourse. Les pages Nourriture, Bois et Fer disent ce qu'un contrat apporte.
- Quand Sciences ne trouve pas de charbon sous la ville, le message conseille maintenant le contrat. L'aide a une partie « Les contrats de la Bourse ».
- L'environnement de test fait venir un convoi à la demande.
- Sauvegarde au format 20. Une ville d'avant se rouvre, sans contrat.

Fichiers : `bench/ages/contrats.gd` (nouveau : signer, rompre, convois, livraison), `age5.gd` (nombres et textes), `commerce.gd`, `cite.gd`, `gens.gd`, `village.gd`, `sauvegarde.gd` (règles), `dessin.gd` (chargements), `ordres.gd`, `hud.gd`,
`gestion_camp.gd`, `fenetres.gd`, `passage.gd`, `essai.gd` (écran). Modèles : trois chargements dans `outils/blender/ages/age05_industrie.py`. Essai : `outils/tests/test_bourse.gd`, en six parties (tableau, signer, livrer,
repartir, bourse, rouvrir).

**Corrigé en chemin**

- Un contournement : se faire livrer pendant une foire, rompre le contrat, puis revendre avec le gain. La règle des cinq jours le ferme.
- L'essai de l'interface ne voyait pas les erreurs de script : 35 y passaient inaperçues depuis l'arrivée du charbon, dans l'essai seulement. Il les compte maintenant comme des échecs.

Vérifié ici, sans carte graphique : la série entière, 4 298 contrôles, sans échec, en 10 min 17 s ; 86 défauts mis exprès dans des copies, tous vus, l'un d'eux après avoir durci un contrôle. Non vérifié : la fluidité sur votre PC, et une
partie jouée à la main du début à la fin de l'âge.

Les paysans en trop sont dans la partie 36. Le passage à l'Âge VI est dans la partie 38.

## 36. Les paysans en trop (validés par le propriétaire le 28 décembre 2026, avec tous leurs nombres)

La dernière règle de l'Âge V dans `docs/ARBRE_DES_AGES.md` : « à chaque âge, il faut moins de monde aux champs. Les paysans en trop partent travailler dans la zone la plus récente, et déménagent si besoin. » Le reste [PI] est proposé.

![Une famille quitte les champs pour une fabrique](ages/paysans5_depart.jpg)
![Ce que les récoltes nourrissent, dans Gestion](ages/paysans5_gestion.jpg)

Rien à faire : une famille de paysans déménage d'elle-même. Elle laisse sa ferme et son champ, qui attendent quelqu'un d'autre.

| Mes propositions [PI] | |
|---|---|
| Où | un bâtiment vide et fini de la zone industrielle ; tant qu'elle n'est pas ouverte, une boutique |
| Quand | une famille par jour au plus, dès l'Âge V |
| En trop | les fermes qui restent doivent suffire de deux façons : une pour trois maisons, boutiques ou fabriques (deux sans la Rotation des cultures), et des récoltes qui nourrissent toutes les familles, même au complet |
| Les récoltes | la moyenne des deux derniers jours entiers, sans votre part. On ne sait donc rien avant deux jours |
| Qui | la famille la plus proche, une fois sa récolte rentrée ; pas pendant un coup de main |
| Personne ne part | sans marché, pendant une crise, si les fabriques manquent de bois ou de fer, ou si l'eau barre le chemin |

- Un message annonce chaque départ. L'ancien paysan change de vêtements et devient fabricant ou marchand.
- Gestion, page Zones, dit combien d'habitants les récoltes nourrissent, et combien il faudra en nourrir quand les familles seront au complet.
- L'environnement de test a un bouton « Un paysan change de zone ». Il fait partir quelqu'un même si aucune ferme n'est de trop, et libère une place s'il le faut.
- La sauvegarde reste au format 20. Une ville d'avant se rouvre et compte ses récoltes à partir de ce jour.

**À savoir** : dans la ville toute prête de l'environnement de test, personne ne part de soi-même. Ses 11 fermes nourrissent environ 370 habitants, et ses familles au complet seraient 857 : aucune ferme n'est de trop. Trois familles y avaient
même faim au quatorzième jour, réserve pleine : depuis, le marché puise dans la réserve (partie 37). Avec l'aqueduc et les Immeubles de brique, une maison pleine compte 45 personnes, plus que ce qu'une ferme nourrit (environ 34) ; la règle « une ferme pour trois maisons », qui place les
personnes sans ouvrage, est alors trop faible. Elle n'est pas changée.

Fichiers : `bench/ages/zones.gd` (récoltes comptées, départ), `age5.gd` (nombres), `hud.gd`, `gestion_camp.gd`, `fenetres.gd`, `essai.gd` (écran). Essai : `outils/tests/test_paysans.gd`, en cinq parties (calcul, depart, retenus,
annonces, suite).

Vérifié ici, sans carte graphique : la série entière, 4 353 contrôles, sans échec, en 10 min 28 s ; 47 défauts mis exprès dans des copies, tous vus, trois d'entre eux après avoir durci les contrôles. Non vérifié : la fluidité sur votre PC,
et une partie jouée à la main du début à la fin de l'âge.

## 37. Le marché achète à votre réserve, et quatre corrections (demandés par le propriétaire le 28 décembre 2026)

Le propriétaire a choisi, le 28 décembre 2026, que le marché achète de la nourriture à la réserve quand les récoltes ne suffisent pas. Le reste [PI] est proposé.

![La fiche de la Bourse : ce que le marché a acheté, et ce qu'il vous laisse](ages/reserve5_bourse.jpg)

| Mes propositions [PI] | |
|---|---|
| Quand | dès l'Âge V, à chaque repas que ni les récoltes ni les vivres de crise ne couvrent |
| Prix | 20 pièces les 100, celui du marché. La part et les pouvoirs du marché s'y ajoutent, et le cours ne bouge pas |
| Ce qu'il vous laisse | 1 000 au départ ; 300 ou 3 000 au choix, sur la fiche de la Bourse |
| Où | il faut un marché en service. Sans lui, les familles ont faim, comme avant |
| Paysans en trop | la réserve au-dessus de ce qu'il vous laisse compte pour dix jours de repas : une réserve pleine laisse partir plus tôt des paysans |

- Un message annonce le premier achat. La Bourse et Gestion, page Zones, donnent ceux d'hier et d'aujourd'hui.
- Mesuré dans la ville toute prête : plus aucune famille n'a faim jusqu'au jour 24, dernier jour mesuré. Le marché achète alors 1 500 par jour, et la réserve descend de 12 600 à 6 800 : elle tiendrait un mois environ. À vous de la remplir, par un contrat
  de nourriture (partie 35), des champs, ou une zone agricole plus grande.
- La sauvegarde reste au format 20. Une ville d'avant se rouvre avec le réglage de 1 000.

**Quatre corrections, après l'analyse du projet :**

| Correction | Résultat |
|---|---|
| Une seule image par matière pour tous les âges, dans `modeles/commun/`, compressée pour la carte graphique | 320 images deviennent 109. Dans la ville toute prête de l'Âge V, elles prennent 33 Mo de mémoire graphique au lieu de 284, sans différence visible |
| Herbe en carrés plus grands | **non faite** : mesurée d'abord, elle ne fait rien gagner (3 202 appels de dessin au lieu de 3 210). Ce sont les ombres qui coûtent : les deux tiers des appels |
| Documentation remise à jour, et nom de version | `age-of-serenity_v0.5` [PI], pour l'Âge V complet, au lieu de `cite-baseline_v1.0-optimisation` |
| Fichiers inutiles retirés | deux extensions de l'éditeur dont le jeu ne se servait pas (SunshineClouds2 et Plant Generator, 14 Mo), six images oubliées à la racine (11 Mo), 19 fonctions jamais appelées |

Fichiers : `bench/ages/zones.gd` (`_acheter`), `age5.gd` (nombres), `hud.gd`, `gestion_camp.gd`, `fenetres.gd` (écran) ; `outils/blender/ages/camp_jeu.py` range désormais les images dans `modeles/commun/`. Essais : `outils/tests/test_paysans.gd`, partie
reserve, et `test_age5.gd`, partie texte.

Vérifié ici, sans carte graphique : la série entière, 4 375 contrôles, sans échec, en 9 min 35 s ; 29 défauts mis exprès dans des copies, tous vus ; une ouverture complètement neuve du projet, sans erreur ; des vues de loin et de près avant et après,
à moins de 1 % d'écart. Non vérifié : la fluidité sur votre PC.

Le passage à l'Âge VI est dans la partie 38.

## 38. Le passage à l'Âge VI (validé par le propriétaire le 28 décembre 2026, avec tous ses nombres)

Les conditions, la recherche, les trois monuments et la transformation rue par rue sont ceux que le propriétaire a validés (`docs/ARBRE_DES_AGES.md`).
Les nombres qui n'y étaient pas ont été validés ensuite.

![La ville de l'Âge VI](ages/age6_ville.jpg)
![La préfecture](ages/age6_hotel.jpg)
![Le Grand magasin](ages/age6_magasin.jpg)
![Une rue de fermes refaite](ages/age6_fermes.jpg)
![Les fabriques refaites, et leurs fumées](ages/age6_fabriques.jpg)
![Les habits du XIXe siècle](ages/age6_gens.jpg)
![Ce que l'Âge VI demande](ages/age6_conditions.jpg)
![Une fenêtre dit ce qui a changé](ages/age6_annonce.jpg)
![L'accueil à l'Âge VI](ages/age6_accueil.jpg)

| Condition | Remplie quand |
|---|---|
| Savoirs des manufactures | Sciences, Mécanismes et Production manufacturière connus |
| Industrie | la Manufacture royale et la Fonderie royale en service, et du charbon assuré : un gisement trouvé, ou un contrat signé à la Bourse |
| Métiers | moins de la moitié des travailleurs aux champs. Travailleurs : tout le monde, sauf les soldats. Aux champs : qui habite une ferme, qui a son poste à un champ ou à un élevage, ou qui y est envoyé |
| Deux au choix sur quatre | Trésor ; Terres lointaines ; Administration ; Tissus |
| Trésor | 12 mois de dépenses en caisse, et 3 000 pièces au moins (validé) |
| Terres lointaines | Cartographie connue et un galion en service |
| Administration | Administration et Fiscalité connues |
| Tissus | 60 tissus par jour, trois jours de suite, sans compter celui-ci (validé) |

La recherche se lance à l'hôtel de ville : 2 400 pièces, 1 200 fer, 4 jours, un quart de moins avec l'Écriture, et moins encore avec l'Imprimerie. Ni crise, ni nombre
d'habitants à atteindre. Si une condition se perd en route, la recherche attend et dit laquelle.

- **Un mois** dure un jour de jeu, comme pour l'emprunt de la banque.
- **Ce que comptent les dépenses** : les achats au marché, les livraisons des contrats, l'emprunt que l'on rend ; la moyenne des cinq derniers jours. Bâtir, chercher et former
  n'y entrent pas : cela ne revient pas chaque jour. Le prix de la recherche elle-même ne vide pas le trésor pendant qu'elle avance.
- **Soixante tissus par jour** : un tisserand en fait 24, ou 48 avec les métiers à tisser améliorés. Il en faut donc trois, ou deux avec cette évolution, sans un jour d'arrêt.

| Ce qui change à l'Âge VI | |
|---|---|
| L'hôtel de ville | devient la préfecture, au même endroit |
| La Ferme royale | devient la Halle aux grains : même réserve, même mouture, Grande moisson |
| La Bourse | devient le Grand magasin : achats, ventes, caravanes, commandes, foires et contrats comme avant |
| La ville | se refait rue par rue : 5 fer par bâtiment. Fermes, maisons, boutiques, et pour la première fois les fabriques |
| Les immeubles | gardent leurs places ; ils se refont en brique et en pierre, sous des combles de zinc |
| Les habitants | gardent maison et travail ; leurs descendants portent un prénom et des habits du XIXe siècle |

- Tout le reste demeure : réserves, bâtiments, routes, zones, évolutions, soldats, contrats. Les évolutions des âges d'avant se cherchent encore.
- L'accueil prend le décor de la Révolution industrielle de la maquette du propriétaire : une machine à vapeur à balancier qui tourne, un levier qui va au numéro du choix visé,
  la ville et ses cheminées derrière la verrière, l'express qui passe. Un clic sur le volant, le robinet ou la verrière les fait réagir. Le décor réduit seul sa finesse si
  la carte graphique peine.
- Les matières gardent leurs noms de l'Âge V, fer et pièces compris : ce sont les évolutions de l'Âge VI qui les changeront.
- L'environnement de test propose l'Âge VI, et l'Âge V y gagne « Prêt à passer ».
- Sauvegarde au format 21. Une ville d'avant se rouvre à l'Âge V, ses maisons comme elle les avait ; ses dépenses et ses tissus se comptent depuis ce jour.

Fichiers : `bench/ages/age6.gd` (nombres), `village.gd`, `commerce.gd` (dépenses), `industrie.gd` (tissus), `zones.gd` (qui est aux champs), `rues.gd`, `passage.gd`, `corps.gd`. Modèles :
`outils/blender/ages/age06_ville.py` et `age06_monuments.py`. Accueil : `bench/accueil/ages/decor_06.gd`. Essai : `outils/tests/test_age6.gd`, en huit parties (texte, conditions, comptes,
passer, rues, ecran, garder, accueil).

Vérifié ici, sans carte graphique : la série entière, 4 567 contrôles, sans échec, en 10 min 17 s ; 50 défauts mis exprès dans des copies, tous vus, dont un après avoir durci un contrôle ; des vues de la ville,
de l'écran et de l'accueil regardées une à une.

**Venu ensuite** : les onze évolutions civiles et les bâtiments de l'Âge VI (partie 39).

## 39. La ville de l'Âge VI (validée par le propriétaire le 29 décembre 2026, avec tous ses nombres)

Onze des quatorze évolutions et huit bâtiments neufs de `docs/ARBRE_DES_AGES.md` : noms, lieux, demandes, tailles et effets sont ceux du document. Ce qui est marqué [PI] n'y était pas chiffré :
ce sont mes propositions.

![La ville](ages/ville6_large.jpg)
![La mine de charbon et ses molettes](ages/ville6_mine.jpg)
![L'usine sidérurgique](ages/ville6_siderurgie.jpg)
![L'usine mécanique](ages/ville6_usine.jpg)
![La centrale électrique](ages/ville6_centrale.jpg)
![La gare](ages/ville6_gare.jpg)
![Le train sur sa voie](ages/ville6_train.jpg)
![Un camion](ages/ville6_camion.jpg)
![Le puits de pétrole](ages/ville6_puits.jpg)
![L'hôpital](ages/ville6_hopital.jpg)
![L'école publique](ages/ville6_ecole.jpg)
![Un quartier ouvrier](ages/ville6_ouvriers.jpg)
![Le télégraphe et les prix de chaque ville](ages/ville6_telegraphe.jpg)
![L'arbre des évolutions](ages/ville6_arbre.jpg)

| Évolution | Où | Demande | Prix | Ce qu'elle change |
|---|---|---|---|---|
| Machine à vapeur | préfecture | rien | 2 000 pièces, 1 000 fer | manufactures et carrières deux fois plus rapides, un charbon par objet [PI] ; ouvre la mine |
| Sidérurgie | usine sidérurgique | rien | 1 000 pièces, 500 fer | l'acier : murs, préfecture, château et engins de siège, moitié plus de points de vie |
| Machines-outils | usine mécanique | rien | 1 000 pièces, 500 fer | usines, manufactures et fabriques : moitié plus |
| Standardisation | usine mécanique | Machines-outils | 1 000 pièces, 500 fer | usines, trains, camions et armes 30 % moins chers |
| Moteur thermique | usine mécanique | Machines-outils | 2 000 pièces, 1 000 fer | le camion et le puits ; le pétrole est marqué sur la carte |
| Rails et locomotives | gare | rien | 1 000 pièces, 500 fer | le train |
| Télégraphe | centre de transmissions | rien | 1 000 pièces, 500 fer | ventes + 25 %, et les prix des trois villes voisines |
| Antisepsie | hôpital | rien | 1 000 pièces, 500 fer | malades et blessés guérissent encore deux fois plus vite |
| Engrais | usine mécanique | rien | 1 000 pièces, 500 fer | récolte + 25 % |
| Enseignement public | école publique | rien | 1 000 pièces, 500 fer | une personne formée fait un quart de plus |
| Logement ouvrier | préfecture | rien | 1 000 pièces, 500 fer | les quartiers ouvriers : deux fois plus d'habitants par maison de la zone résidentielle |

| Bâtiment | Prix [PI] | Ce qu'il fait |
|---|---|---|
| Mine de charbon | 400 fer | dix mineurs ; 24 charbon par personne et par ouvrage, soit huit fois par jour. Sur un gisement, ou n'importe où avec un contrat de charbon : c'est alors un dépôt |
| Usine sidérurgique | ne se bâtit pas, ou 700 fer | la Manufacture royale le devient dès qu'une mine a servi : à chaque bien, deux charbon donnent deux fer, ou deux acier avec la Sidérurgie |
| Centrale électrique | 700 fer | cent charbon par jour ; rues éclairées, familles plus contentes, fabriques des zones moitié plus rapides. Une seule suffit |
| Usine mécanique | 600 fer | quatre recherches ; trois camions |
| Puits de pétrole | 400 fer | quatre foreurs, cinq pétrole par ouvrage ; sur un gisement, ou avec un contrat |
| Gare | 800 fer | un train, et sa voie jusqu'au bord de la carte |
| Centre de transmissions | 400 fer | le télégraphe |
| Hôpital | 500 fer | malades et blessés guérissent deux fois plus vite, partout dans la ville |
| École publique | 400 fer | forme dix personnes par jour, celles qui ont un métier d'abord |

- **Ce que chacun demande** : la mine et l'usine mécanique, la Machine à vapeur ; la centrale, la Machine à vapeur et une mine ; la gare, la Machine à vapeur et la Sidérurgie ; le puits, le Moteur
  thermique. Les autres se bâtissent dès le début de l'âge.
- **Le charbon** : avec la Machine à vapeur, le compteur de bois devient celui du charbon. Rien n'est perdu : votre bois et le charbon déjà livré s'y ajoutent, le bois coupé y va encore, en charbon de
  bois [PI]. Un contrat de bois devient un contrat de charbon.
- **Quand il manque** [PI], les machines s'arrêtent, le jeu le dit, et tout le monde travaille encore, à la main. Elles ne touchent jamais à ce que vous gardez (la réserve choisie pour les
  fabriques), et repartent quand il y a 50 charbon de plus.
- **L'acier** : avec la Sidérurgie, le compteur de fer devient celui de l'acier, sans rien perdre.
- **Le pétrole** [PI] : jusqu'à deux gisements, de 80 à 280 m du centre, toujours les mêmes sur une carte. Une terre sur trois n'en a pas : le Grand magasin signe alors un contrat de pétrole.
- **Le camion** [PI] : 200 pièces et 150 fer, à l'usine mécanique. Il va et vient tout seul par la route, deux fois et demie plus vite qu'une caravane, en rapporte quatre fois le gain, et brûle dix
  pétrole par voyage.
- **Le train** [PI] : 1 000 pièces et 500 fer, à la gare. Il rapporte vingt fois une caravane, brûle cinquante charbon par voyage et ramène dix voyageurs, qui s'installent s'il reste de la place.
- **La voie** se pose avec la gare. Elle contourne les bâtiments, l'eau, les pentes, les gisements et, si elle peut, les zones et les bois ; elle abat les arbres qu'elle frôle. Le train entre d'un
  côté et sort de l'autre quand les deux sont libres ; sinon, il repart par où il est venu. Rien ne se bâtit dessus, mais les routes la coupent. Sans passage possible, la gare se refuse et rien
  n'est payé. Démolir la gare enlève la voie.
- **Les prix des villes** [PI] : pour chaque matière, une des trois villes paie un quart de plus que le marché. Korra veut de la nourriture et des tissus, Thalis du charbon et du fer, Ombrane des biens et des livres. Le télégraphe montre les trois listes et dit laquelle paie le mieux.
- **Les quartiers ouvriers** : un immeuble ouvrier loge 60 personnes au lieu de 30, une fois refait. Les fermes et les boutiques n'en ont pas [PI].
- Le menu « Bâtir » s'ouvre sur une page de plus, « Révolution industrielle ». L'arbre commence par l'Âge VI, Gestion compte 87 évolutions, l'aide explique le charbon, les camions et les trains.
- L'environnement de test bâtit la ville complète de l'Âge VI, un camion et un train déjà en route.
- Sauvegarde au format 22. Une ville d'avant se rouvre sans charbon brûlé, sans pétrole et sans voie.

**Venus ensuite** : l'armée (partie 40), la zone de bureaux (partie 41), les équipes que l'on dirige (partie 42) et le passage à l'Âge VII (partie 43).

**Venu ensuite** : l'armée de l'Âge VI (partie 40).

Fichiers : `bench/ages/age6.gd` (nombres), `vapeur.gd` (charbon, machines, école, voies, trains), `royaume.gd` (pétrole), `contrats.gd`, `cite.gd` (camions), `village.gd`, `zones.gd`, `gens.gd`
(règles) ; `dessin_vapeur.gd` (voies, trains, camions, molettes, balancier), `dessin.gd`, `hud.gd`, `ordres.gd`, `arbre.gd`, `gestion_camp.gd`, `plan_camp.gd`, `fenetres.gd` (écran). Modèles :
`outils/blender/ages/age06_batir.py` et `age06_machines.py`. Essai : `outils/tests/test_ville6.gd`, en neuf parties (donnees, charbon, usines, energie, voyages, soins, ouvriers, menus, sauver).

Vérifié ici, sans carte graphique : la série entière, 4 752 contrôles en 10 min 29 s ; un seul échouait, l'ancienne liste des cheminées, mise à jour puis rejouée seule sans échec. 82 défauts mis
exprès dans des copies, tous vus, dont six après avoir durci les contrôles. Dix-sept voies tracées sur des terrains différents : quinze sortent des deux côtés, deux d'un seul. Des vues de la ville,
de chaque bâtiment, du train, du camion et de l'écran regardées une à une.

Pas vérifié : la fluidité sur le PC du propriétaire, et une partie jouée à la main du premier au dernier jour de l'âge. À surveiller : un train vers Korra rapporte environ 1 500 pièces par voyage.

## 40. L'armée de l'Âge VI (validée par le propriétaire le 29 décembre 2026, avec tous ses nombres)

Les trois dernières évolutions de l'âge, le fort moderne et la manufacture d'armes de `docs/ARBRE_DES_AGES.md` : noms, lieux, demandes, tailles et effets sont ceux du document. Ce qui est marqué
[PI] n'y était pas chiffré : ce sont mes propositions.

![Le fort moderne](ages/armee6_fort.jpg)
![La manufacture d'armes](ages/armee6_manufacture.jpg)
![Deux fusiliers, deux réservistes et un canon d'acier](ages/armee6_soldats.jpg)
![Un tir de fusils](ages/armee6_tir.jpg)
![La réserve devant le fort](ages/armee6_reserve.jpg)
![Des pillards et leurs fusils](ages/armee6_pillards.jpg)
![Leur fort retranché](ages/armee6_retranche.jpg)
![Vos canons devant leur fort](ages/armee6_assaut.jpg)
![La fiche du fort et les boutons de la réserve](ages/armee6_fiche.jpg)

| Évolution | Où | Demande | Prix | Ce qu'elle change |
|---|---|---|---|---|
| Fortifications et réserve | fort moderne | rien | 1 000 pièces, 500 fer | un habitant sur vingt prend les armes en cas d'alerte |
| Armes à répétition | manufacture d'armes | Armes à feu | 1 000 pièces, 500 fer | les fusiliers, les réservistes et les tireurs du fort tirent deux fois plus vite |
| Artillerie rayée | manufacture d'armes | Artillerie | 1 000 pièces, 500 fer | le canon mobile porte à 60 m au lieu de 40 ; pas la bombarde |

| Bâtiment | Demande | Prix [PI] | Ce qu'il fait |
|---|---|---|---|
| Fort moderne | Fortification bastionnée et Sidérurgie | ne se bâtit pas, ou 1 200 fer | la forteresse le devient, au même endroit ; il défend 60 m au lieu de 45 [PI], donc plus loin que les canons des pillards, qui tirent de 50 m ; mêmes 50 places à l'abri |
| Manufacture d'armes | Sidérurgie | ne se bâtit pas, ou 500 fer | celle de l'Âge V le devient, au même endroit ; elle forme les fusiliers et, en plus de la fonderie d'artillerie, les canons |

| Soldat [PI] | Prix | Points de vie | Coup | Rôle |
|---|---|---|---|---|
| Fusilier | celui du mousquetaire | 40 | 12 toutes les 2,2 s, à 26 m ; toutes les 1,1 s avec les Armes à répétition | le mousquetaire, sous l'uniforme et le nom de l'Âge VI |
| Réserviste | rien : on ne le forme pas | 30 | 8 au même rythme et à la même portée | un habitant appelé le temps d'un raid |

- **La réserve** : à l'annonce d'un raid, un habitant sur vingt (un au moins) laisse son travail, prend un fusil et se range devant le fort, ou à son drapeau. Les habitants installés partent les
  premiers, du plus proche du fort au plus loin [PI] ; ensuite, ceux que l'on dirige. On les commande comme des soldats.
- **Ce qu'elle coûte** : une boutique ou une fabrique dont le maître est appelé ferme jusqu'à son retour. Un réserviste tué est un habitant de moins. Un blessé le reste.
- **Le raid fini**, chacun rend son fusil, rentre chez lui ou reprend l'ouvrage qu'il faisait.
- **Deux boutons sur la fiche du fort** [PI] : lever ou renvoyer la réserve, et la laisser ou non se lever seule à chaque raid. Hors d'un raid, elle ne se lève pas : le jeu dit pourquoi.
- Le canon de la ville est d'acier ; celui des pillards reste de bronze. Les soldats ont l'uniforme de drap et le pantalon, les réservistes gardent leurs habits.

| Les pillards à l'Âge VI [PI] | |
|---|---|
| Leur fort | il est retranché au moment du passage, au même endroit, même si la cité l'avait détruit. Un raid ne vient pas avant quatre jours |
| Les gardes | douze, en caban. Leurs fusils frappent comme leurs arquebuses, deux fois plus souvent |
| Les raids | trente pillards au plus, au lieu de quinze ; un sur deux a un fusil, et un canon vient pour huit. L'alerte dit combien |
| Leurs fusils | ils tirent à 20 m, toutes les 3 s, deux fois plus fort qu'une massue, et seulement sur qui porte une arme |

Raids simulés. Ce sont des ordres de grandeur, pas une partie jouée :

| Raid | Défense | Résultat |
|---|---|---|
| 15 pillards | le fort moderne seul | repoussés en 202 s |
| 30 pillards | le fort moderne seul | repoussés en 255 s, 23 tués, rien de perdu |
| 30 pillards | le fort et 8 à 16 réservistes | repoussés en 178 à 187 s, rien de perdu |
| 15 pillards | la forteresse de l'Âge V, sans Sidérurgie | repoussés en 212 s |
| 30 pillards | la forteresse de l'Âge V, sans Sidérurgie | elle tombe, 300 nourriture volées ; avec 8 fusiliers, elle tient |
| 15, puis 30 pillards | ni fort ni soldat | 300, puis 600 nourriture volées |
| 30 pillards | 8 fusiliers sans fort | repoussés, un mort |

Assaut simulé contre le fort retranché, avec 8 fantassins lourds, 6 chevaliers, 10 fusiliers et 4 canons : pris en 51 s, 27 debout sur 28 ; en 46 s avec l'Artillerie rayée.

- L'arbre a une branche « Armes » de plus à l'Âge VI, Gestion compte 90 évolutions, l'aide et la fenêtre du passage expliquent la réserve et les fusils des pillards.
- Sauvegarde au format 23. Une ville d'avant se rouvre ; à l'Âge VI, un message y annonce le fort retranché.

**Corrigé en chemin**

- La fiche d'un bâtiment restée ouverte quand une recherche aboutit ne montrait pas ce qu'elle venait d'ouvrir. Elle se refait maintenant, à tous les âges.
- Un grand raid lancé depuis l'environnement de test, hors de toute crise, finissait sur une erreur et sans message. Il se termine maintenant comme un autre raid.
- La jambe se voyait par endroits à travers le pantalon des habitants de l'Âge VI, et le tablier des femmes avait des trous.

Fichiers : `bench/ages/age6.gd` (nombres), `reserve.gd` (la réserve), `chateau.gd` (fort moderne), `combat.gd` (fusils des pillards), `repaire.gd` (fort retranché), `village.gd`, `gens.gd`, `zones.gd`,
`crise.gd`, `camp.gd`, `sauvegarde.gd` (règles) ; `corps.gd`, `dessin.gd`, `dessin_armee.gd`, `dessin_industrie.gd`, `hud.gd`, `ordres.gd`, `commandes.gd`, `fenetres.gd`, `passage.gd`, `arbre.gd`
(écran). Modèles : `outils/blender/ages/age06_armee.py`. Essai : `outils/tests/test_armee6.gd`, en neuf parties (texte, formes, cadence, fort, appel, fusils, prise, fiches, reouvrir).

Vérifié ici, sans carte graphique : la série entière, 4 924 contrôles réussis en 11 min 33 s ; un seul échouait, l'ancienne phrase de la fiche du château, mise à jour puis rejouée seule sans échec.
70 défauts mis exprès dans des copies, tous vus, dont deux après avoir durci un contrôle et mieux choisi une faute. Des vues du fort, de la manufacture, des soldats, de la réserve, des pillards, de
leur fort, d'un assaut et de l'écran regardées une à une.

Pas vérifié : la fluidité sur le PC du propriétaire, et une partie jouée à la main du premier au dernier jour de l'âge. À surveiller : trente pillards et la réserve font une cinquantaine de
combattants de plus à l'écran.

**Venus ensuite** : la zone de bureaux (partie 41), les équipes que l'on dirige (partie 42) et le passage à l'Âge VII (partie 43).

## 41. La zone de bureaux, les rayons et la part en pièces (29 décembre 2026, à valider)

La cinquième zone et le rôle du marché à l'Âge VI, tels que le propriétaire les a validés dans `docs/ARBRE_DES_AGES.md`. Les nombres marqués [PI] n'y étaient pas : ce sont mes propositions.

![Une rue de bureaux](ages/bureaux6_rue.jpg)
![Les bureaux et leur quartier](ages/bureaux6_quartier.jpg)
![Les cinq zones au cadran](ages/bureaux6_zones.jpg)
![Le Centre de transmissions et le Grand projet](ages/bureaux6_projet.jpg)

| La zone de bureaux | |
|---|---|
| Ce qui l'ouvre | l'Âge VI, le Télégraphe et un Centre de transmissions en service : c'est son monument |
| Ce qui y pousse | des bureaux, seuls et sans rien vous coûter, collés à la route et à leurs voisins ; un pour cinq maisons ou fermes habitées [PI] |
| Qui y vit | un directeur ou une directrice, avec sa famille, au-dessus |
| Qui y travaille | le directeur et quatre employés [PI], venus des maisons ; ils touchent un salaire |
| Ce qu'ils rapportent | un service toutes les 15 secondes par personne, payé 8 pièces [PI] ; moitié plus avec l'Électricité. Votre part (10, 20 ou 30 %) va dans la caisse, le directeur garde le reste |
| Ce qui les arrête | sans le Centre de transmissions, plus aucune commande n'arrive |
| Grand projet | le pouvoir du monument : la prochaine recherche, passage d'âge compris, prend deux fois moins de temps, au même prix. Annuler la recherche le rend |

- Un paysan en trop va maintenant vers les bureaux : c'est la zone la plus récente (partie 36).
- **Les rayons du Grand magasin** : dix habitants y achètent ensemble un objet par jour [PI], poterie, tissu, bien ou livre, au prix du marché. On vous laisse toujours cinquante objets de chaque sorte [PI]. Tant que les rayons
  sont garnis, chaque famille est plus contente et un quart de personnes en plus arrivent : c'est l'effet écrit dans l'arbre.
- **Votre part arrive en pièces dès l'Âge VI** : la règle validée est « En nature, puis en argent ». La nourriture et les biens de votre part sont vendus au prix du marché, au lieu d'entrer dans la réserve.

Les quatre premiers jours de la même ville complète, avant et après cette partie. C'est une simulation, pas une partie jouée :

| | Avant | Après |
|---|---|---|
| Pièces gagnées | 16 339 | 17 566 |
| Nourriture mise en réserve | 3 568 | 2 008 |

La réserve se remplit donc moins vite. Elle reste nourrie par vos propres champs et par le marché.

Fichiers : `bench/ages/bureaux.gd` (règles), `age6.gd` (nombres), `commerce.gd` (rayons), `zones.gd` et `industrie.gd` (part en pièces), `village.gd` (Grand projet). Modèles : `outils/blender/ages/age06_equipes.py`.
Essai : `outils/tests/test_bureaux.gd`, en huit parties (papiers, ouverture, services, projet, rayons, argent, fiches, retour).

## 42. Les équipes de la ville (29 décembre 2026, à valider)

À partir de l'Âge VI, le joueur ne dirige plus que six équipes, automatiques par défaut : la règle du propriétaire. Les militaires sont ceux de la partie 40. Voici les cinq autres.

![Les pompes quittent la caserne](ages/equipes6_depart.jpg)
![Un incendie](ages/equipes6_feu.jpg)
![Un agent arrête un cambrioleur](ages/equipes6_police.jpg)
![Une ambulance](ages/equipes6_ambulance.jpg)
![Les éboueurs en tournée](ages/equipes6_tournee.jpg)
![La décharge](ages/equipes6_decharge.jpg)
![Une rue sale](ages/equipes6_ordures.jpg)
![Une maison brûlée](ages/equipes6_brule.jpg)
![Les métiers de la ville](ages/equipes6_gens.jpg)

| Équipe | Bâtiment | Combien [PI] | Seule, elle… | Clic droit |
|---|---|---|---|---|
| Pompiers | Caserne de pompiers, 350 fer [PI] | 2 pompes à cheval | part à chaque incendie | sur un feu : l'éteindre ; ailleurs : y attendre |
| Police | Commissariat, 300 fer [PI] | 4 agents | court après les voleurs ; deux patrouillent, deux restent | sur un voleur : l'arrêter ; sur une rue : y faire des rondes |
| Ambulances | Hôpital | 2 ambulances | va chercher les malades et les ramène | sur un malade : le soigner ; ailleurs : y attendre |
| Éboueurs | Décharge, 150 fer [PI] | 2 tombereaux | fait la tournée des portes | sur une rue : la tournée de ce quartier |
| Ouvriers des travaux publics | la préfecture | ceux que vous dirigez encore | va aux chantiers que vous posez et rebâtit ce qui a brûlé, cinq par chantier | comme avant |

- Les trois bâtiments neufs n'ont pas de condition. Leurs équipes n'occupent aucun logement et ne se paient pas ; si quelqu'un meurt, un remplaçant arrive en cinq secondes.
- **R**, ou un clic droit sur leur bâtiment, les rappelle. Un ordre du joueur passe toujours avant leur service.

| Ce qui arrive en ville [PI] | À quel rythme | Temps pour agir | Si personne ne vient |
|---|---|---|---|
| Incendie | un par jour pour 120 maisons habitées, un tous les deux jours au plus | 90 s | il ne reste que la moitié du bâtiment. Ses habitants et vos ouvriers le rebâtissent, sans rien repayer |
| Cambriolage | de même | 45 s | le voleur prend 2 % de la caisse, entre 20 et 200 pièces |
| Malaise | un par jour pour 80 maisons habitées, trois en quatre jours au plus | 60 s | la famille perd un des siens |

- Rien n'arrive pendant les deux premiers jours de l'âge. Aucun voleur ne vient à moins de 40 m d'un agent.
- **Les ordures** : une par habitant et par jour. Au bout de quatre jours sans tournée, la rue est sale et la famille moins contente. Un tombereau en porte 200, puis va les vider.
- À l'écran, un anneau rouge au-dessus du bâtiment dit le temps qui reste, la carte du coin fait battre un point, et la fiche dit qui est en route.
- L'ambulance porte une croix verte : la croix rouge est un emblème protégé par la loi.

Fichiers : `bench/ages/equipes.gd` (règles), `dessin_equipes.gd` (voitures, feu, ordures), `age6.gd` (nombres), `gens.gd`, `commandes.gd`, `hud.gd`. Modèles : `outils/blender/ages/age06_equipes.py`.
Essai : `outils/tests/test_equipes.gd`, en dix parties (tableau, former, feux, voleurs, malades, ordures, travaux, hasard, ecran_eq, garder_eq).

## 43. Le passage à l'Âge VII (29 décembre 2026, à valider)

Les conditions, la recherche et les trois monuments sont ceux que le propriétaire a validés. Les deux seuils de réserve et la durée sans rupture sont proposés [PI].

![La ville de l'Âge VII](ages/age7_ville.jpg)
![Le centre de contrôle](ages/age7_centre.jpg)
![Le Palais des expositions](ages/age7_palais.jpg)
![Les fermes refaites](ages/age7_fermes.jpg)
![Une rue refaite](ages/age7_rue.jpg)
![Les bureaux refaits](ages/age7_bureaux.jpg)
![L'accueil à l'Âge VII](ages/age7_accueil.jpg)

| Condition | Remplie quand |
|---|---|
| Savoirs des moteurs | Moteur thermique, Machines-outils et Standardisation connus |
| Grands ouvrages | une usine sidérurgique, une usine mécanique, une gare et une centrale électrique en service |
| Acier et pétrole | trois jours de suite avec 200 acier et 20 pétrole au moins en réserve [PI] |
| Deux au choix sur quatre | Télégraphe ; Santé ; Train ; Armée de réserve |
| Télégraphe | Télégraphe connu |
| Santé | Antisepsie connue et un hôpital en service |
| Train | votre ville reliée à une autre par un train |
| Armée de réserve | un fort moderne en service, Fortifications et réserve connues |

La recherche se lance à la préfecture : 4 000 pièces, 2 000 acier, 5 jours, moins ce que gagnent l'Écriture, l'Imprimerie et les Sciences, et moitié moins avec un Grand projet. Ni crise, ni nombre d'habitants à atteindre.
Payer la recherche ne compte pas comme une rupture d'acier.

| Ce qui change à l'Âge VII | |
|---|---|
| La préfecture | devient le centre de contrôle, au même endroit |
| La Halle aux grains | devient la Ferme mécanisée |
| Le Grand magasin | devient le Palais des expositions : rayons, foires, commandes et contrats comme avant |
| La ville | se refait rue par rue, 5 acier par bâtiment, bureaux compris : béton, enduit clair, toits plats |
| Les habitants | gardent maison, travail et équipe ; leurs descendants portent un prénom et des habits de 1914 |

- Tout le reste demeure : réserves, bâtiments, routes, zones, évolutions, soldats, équipes, contrats.
- L'accueil prend le décor de l'Ère moderne de la maquette du propriétaire : un abri de sacs de sable et son poste de radio, dont l'aiguille va au choix visé.
- L'environnement de test propose l'Âge VII, et l'Âge VI y gagne « Prêt à passer », un incendie, un vol et un malaise à la demande.
- Sauvegarde au format 24. Une ville d'avant se rouvre à l'Âge VI, sans équipe ni bureau ; ses jours sans rupture se comptent depuis ce jour.

**Corrigé en chemin**

- Une maison brûlée restait dessinée entière.
- « Manufacture d'armes » figurait deux fois dans l'arbre des évolutions, à l'Âge V.
- La fenêtre du passage disait « fer » au lieu d'« acier ».
- La fumée des fabriques de l'Âge VII partait 40 cm trop bas, dans la cheminée.
- La décharge était donnée plus haute que son modèle.
- L'info-bulle « Bâtir » disait des équipes et des soldats qu'il fallait « choisir des personnes » ; elle dit maintenant pourquoi ils ne bâtissent pas.

Fichiers : `bench/ages/age7.gd` (nombres), `village.gd` (conditions), `vapeur.gd` (jours sans rupture), `passage.gd`, `rues.gd`, `arbre.gd`, `corps.gd`. Modèles : `outils/blender/ages/age07_ville.py` et `age07_monuments.py`.
Accueil : `bench/accueil/ages/decor_07.gd`. Essai : `outils/tests/test_age7.gd`, en sept parties (lecture, exigences, passage7, rues7, ecran7, garder7, accueil7).

**Vérifié, parties 41 à 43** (29 décembre 2026, sur la machine de travail, sans carte graphique)

- La série complète, sur l'état enregistré : 5 339 contrôles réussis, aucun échec, 12 min 19 s. La première série avait 12 échecs : le défaut de la fumée, celui de l'info-bulle, et d'anciens essais écrits pour une ville qui s'arrêtait à
  l'Âge VI sans équipe ; ils sont mis à jour.
- 123 défauts mis exprès dans des copies, tous vus par les essais : 104 du premier coup, les autres après avoir durci les contrôles.
- Les écrans et les modèles ont été regardés un par un, à l'Âge VI et à l'Âge VII.
- Pas vérifié : la fluidité sur le PC du propriétaire, et une partie jouée à la main du premier au dernier jour de l'âge.

**Pas encore là** : les évolutions et les autres bâtiments de l'Âge VII. L'arbre des évolutions le dit dans le jeu.
