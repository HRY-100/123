# Age Of Serenity — charte visuelle des âges

Proposition du 23 décembre 2026, **à valider**. Les fiches civ-1 donnent les noms des bâtiments et des unités, mais aucune
direction visuelle : les choix ci-dessous sont des propositions. Le lot d'essai sert à les juger sur des images.

![Le camp de l’Âge I](ages/age_01_camp.jpg)
![Les onze installations de l’Âge I](ages/age_01_installations.jpg)

## 1. Ce qui rend un âge cohérent

1. **Une courte liste de matières par âge.** Un modèle n'emploie que les matières de son âge, plus quelques matières
   communes (couleur du joueur, feu, ombre, plantes, nourriture). La liste est dans `PALETTES`
   (`outils/blender/ages/matieres.py`) et le générateur refuse un modèle qui en sort.
2. **Une forme de toit et un sol par âge**, parce que c'est ce que l'on voit d'en haut.
3. **Une seule couleur de joueur**, toujours sur la matière `camp`, à un endroit prévu pour chaque âge. Aucune autre
   pièce n'est peinte dans cette teinte exacte. Le jeu n'aura qu'une couleur à changer.
4. **Même échelle partout** : mètres, case de 12 m, personnage d'environ 1,75 m, façade vers la rue.
5. **Deux versions de chaque modèle** : de près et de loin, avec les mêmes masses et la même couleur de joueur.

## 2. Les douze âges

| Âge | Matières qui dominent | Formes et toit | Sol | Couleur du joueur |
|---|---|---|---|---|
| I — Préhistoire | peaux, os, bois brut, roche | cônes, dômes, auvents de peau | terre tassée, contour irrégulier | bandes d'ocre, fanions |
| II — Néolithique | chaume, torchis, bois, argile | long toit très pentu jusqu'au sol | terre, potager | guirlande sur la façade |
| III — Antiquité | marbre, enduit ocre et rouge, tuile | bas, cour intérieure, colonnes | dalles claires | tentures entre les colonnes |
| IV — Moyen Âge | moellons, pans de bois, chaux, tuile | étage en saillie, pignon aigu | terre, tonneaux | bannière en potence |
| V — Renaissance | brique, pierre de taille, ardoise | tourelle, lucarnes, symétrie | pavés, buis taillés | bannières, girouette |
| VI — Révolution industrielle | brique, zinc, fer forgé | rangée répétée, cheminées | pavés, grille, réverbère | portes |
| VII — Ère moderne | enduit blanc, béton, métal | angle arrondi, toit-terrasse, bandeaux | trottoir, arbre | enseigne, marquise |
| VIII — Ère atomique | béton préfabriqué, panneaux de couleur | barre haute, façade en grille | dalle de béton, gazon | garde-corps |
| IX — Ère numérique | verre, bois, panneaux solaires | volumes décalés, terrasses plantées | dalles, arbres | auvent d'entrée |
| X — Exploitation spatiale | coques blanches, film doré | cylindres sur pieds, panneaux solaires | régolithe | anneau du module, sas |
| XI — Colonisation planétaire | béton de régolithe imprimé, verre | coupole plantée sur un anneau | régolithe | bandeau de l'anneau, sas |
| XII — Ère interstellaire | nacre, lumière froide, verre | flèche, corolles-jardins, anneau | disque lumineux | collier, bord de l'anneau |

![Âges I à VI](ages/logement_01_06.jpg)
![Âges VII à XII](ages/logement_07_12.jpg)

Les verts des plantes sont les mêmes à tous les âges : c'est le fil qui relie la nature du départ aux jardins de la fin.

## 3. Budgets et contrôles

- Une case : 6 000 triangles de près, 1 000 de loin ; + 60 % par case de plus. [PI]
- Le générateur finit en erreur si un modèle sort de sa palette, de son terrain ou de son budget.
- Lot d'essai : 23 modèles ; de près 1 013 à 5 672 triangles, de loin 342 à 1 212 (le Camp tribal occupe quatre cases).
- Textures calculées par nos scripts, sans aucune image extérieure : pas de question de licence.

## 4. Fabriquer les modèles

```
blender -b -P outils/blender/ages/generer_ages.py -- --sortie assets_blender/ages
```

`--age 1` : les installations de l'Âge I seulement. `--lignee` : les douze logements seulement. Le dossier de sortie n'est
pas versionné. Fichiers : `matieres.py` (matières et palettes), `pieces.py` (tentes, foyers, auvents, toits, fenêtres…),
`age01.py`, `age02.py`, `lignee.py`. Les modèles du jeu, avec chantier et charpente : `camp_jeu.py -- --age 1` ou `--age 2`.

## 5. Reste à faire

- **Brancher les modèles dans le jeu.** Fait pour les douze bâtiments de l'Âge I (`modeles/age_01/`), avec un état de chantier et une charpente, et pour ceux de l'Âge II (`modeles/age_02/`), avec le bateau, le chariot et la palissade. Un modèle a 8 à 18 matières ; le jeu dessine chaque matière à part. Il faudra donc
  les regrouper dans une seule grande image par âge avant de poser des centaines de bâtiments, puis mesurer sur le PC du
  propriétaire. Le coût réel n'a pas été mesuré.
- **Les autres bâtiments** : les fiches en comptent environ 236 sur les douze âges ; les Âges I et II sont
  complets, avec les modèles du camp. Âge II : brique crue, chaume, torchis, lin, terre cuite, cuivre.
- **Les unités, les animaux et le décor** (arbres, rochers) de chaque âge ; ceux de l'Âge I existent, dessinés par `bench/ages/corps.gd`. Les personnages et les arbres de l'image du haut
  viennent des anciens modèles de CITÉ, habillés pour la photo.

## 6. L'interface de chaque âge (24 décembre 2026, à valider)

D'après les maquettes « Douze interfaces » choisies par le propriétaire. Tout l'écran suit : accueil, Cadran, Gestion, fenêtres.

![Le Cadran aux douze âges](ages/themes_cadran.jpg)
![La Gestion aux douze âges](ages/themes_gestion.jpg)

Ces deux planches montrent le même camp, habillé exprès aux couleurs des douze âges. Aujourd'hui, le jeu se joue aux Âges I, II, III (l'entrée) et IX.

| Âge | Fond | Écriture | Lumière | Police du texte | Police des titres |
|---|---|---|---|---|---|
| I — Préhistoire | #1a1411 | #f3e8d8 | #ee9a5c | Alegreya Sans | Alegreya Sans |
| II — Néolithique | #c79d76 | #25130a | #6b1f0f | Source Sans 3 | Marcellus |
| III — Antiquité | #cfb282 | #21150b | #7d2312 | Source Sans 3 | Cinzel |
| IV — Moyen Âge | #241a11 | #efe6d4 | #e2bb74 | Source Sans 3 | Grenze |
| V — Renaissance | #e4d9bd | #1e140c | #7e1a12 | IM Fell English | IM Fell English |
| VI — Révolution industrielle | #232527 | #f1e8d5 | #e3b25c | Besley | Besley |
| VII — Ère moderne | #d9cdae | #1c1610 | #8a1c12 | Courier Prime | Jost |
| VIII — Ère atomique | #0b1a12 | #cbffde | #7df0a4 | Saira | Saira |
| IX — Ère numérique | #0c0e11 | #f4f6f8 | #ff7a5e | Inter | Inter |
| X — Ère orbitale | #cfd3d6 | #12161a | #8a2f06 | B612 | B612 |
| XI — Ère martienne | #24140d | #f7ecdf | #ffb46b | Barlow Semi Condensed | Barlow Semi Condensed |
| XII — Ère interstellaire | #070b14 | #eef3fb | #a9c8ff | Spectral | Spectral |

- Le contraste de tout texte est d'au moins 4,5, celui des icônes de boutons d'au moins 3, vérifié aux douze âges par `outils/tests/test_themes.gd`.
- Les fonds des Âges II et III sont plus clairs que sur les maquettes, sinon le texte secondaire ne se lisait pas.
- Âges à fond clair (II, III, V, VII, X) : sur le plan, le plus proche est le plus foncé ; c'est l'inverse sur fond sombre.
- Quinze polices libres (SIL Open Font License), licences dans `bench/ui/polices/`. Couleurs : `bench/ui/kit.gd`.
