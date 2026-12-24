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
`age01.py`, `lignee.py`.

## 5. Reste à faire

- **Brancher les modèles dans le jeu.** Fait pour les douze bâtiments de l'Âge I seulement (`modeles/age_01/`), avec un état de chantier et une charpente. Un modèle a 8 à 18 matières ; le jeu dessine chaque matière à part. Il faudra donc
  les regrouper dans une seule grande image par âge avant de poser des centaines de bâtiments, puis mesurer sur le PC du
  propriétaire. Le coût réel n'a pas été mesuré.
- **Les autres bâtiments** : les fiches en comptent environ 236 sur les douze âges ; l'Âge I est le seul complet.
- **Les unités, les animaux et le décor** (arbres, rochers) de chaque âge ; ceux de l'Âge I existent, dessinés par `bench/ages/corps.gd`. Les personnages et les arbres de l'image du haut
  viennent des anciens modèles de CITÉ, habillés pour la photo.
