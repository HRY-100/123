# Age of Serenity

RTS de civilisation en solo, sous **Godot 4.7.2**. Le joueur guide sa civilisation à travers
12 âges, de la Préhistoire à l'ère interstellaire, sur des planètes fictives découpées en cartes
qu'on parcourt en zoomant du sol jusqu'au système solaire. Vision complète : `docs/VISION.md`.

## État : lot R1 « Plusieurs cartes »

Depuis l'accueil, le bouton **Explorer le monde** ouvre la planète :

- une planète fictive générée à partir d'une graine, découpée en **32 cartes** (8 × 4) ;
- de près, la carte visée et ses 8 voisines, raccordées sans couture ;
- trois villes sur trois cartes voisines, reliées par des **routes qui passent d'une carte à
  l'autre** (poteaux jaunes aux points de passage) ;
- en dézoomant, on passe à la **vue planète** (fondu) ; un clic sur la planète y redescend ;
- la carte affichée est **simulée en détail** (chaque mois, champ par champ, avec les saisons),
  les autres **en résumé** (un calcul tous les 12 mois, ou dès qu'on les affiche) ;
- les routes transportent la nourriture vers la ville qui en manque ; 1 an = 1 minute.

Commandes : molette = zoom, ZQSD / flèches / clic droit = se déplacer, Espace = pause,
+ / - = vitesse, Échap = accueil.

![Ville et route](docs/apercu_r1_ville.png)
![Vue planète](docs/apercu_r1_planete.png)

Code : `scripts/monde/` (planète, carte, ville, route, simulation) et `scripts/vue/` (affichage).

## Lot R0 « Fondations »

Ce lot pose le projet et branche le référentiel des 12 âges (civ-1) comme données du jeu.

- `donnees/civ1/` : le référentiel tel que fourni (étape 2) : 12 âges, 833 fiches JSON
  (236 bâtiments, 338 unités, 151 technologies, 108 ressources), un README par âge.
- `scripts/donnees/schema_fiche.gd` : contrôle du format d'une fiche (schéma 1.0).
- `scripts/donnees/referentiel.gd` : chargement de toutes les fiches, recherche par identifiant,
  par âge et par catégorie, contrôle des index, des doublons et des prérequis.
- `scripts/donnees/donnees.gd` : chargé au démarrage (autoload `Donnees`) ; tout le jeu lit
  le référentiel par `Donnees.ref`.
- `scenes/accueil.tscn` : écran provisoire qui permet de parcourir les fiches âge par âge.

![Écran d'accueil du lot R0](docs/apercu_r0.png)

## Lancer

1. Ouvrir le dossier dans Godot 4.7.2 (Importer › `project.godot`), puis F5.
2. Tests : double-cliquer `LANCER_TESTS.bat` (les tests passent un par un ; le résumé est dans
   `journaux_tests\<date_heure>\resume.txt`). Sous Linux : `outils/lancer_tests.sh <godot>`.

## Ajouter ou modifier une fiche

Une fiche vit dans `donnees/civ1/Age-N_Sys-Sol/<Catégorie>/Fiches/<ID>.json` et doit figurer
dans l'`index.json` de sa catégorie. Le format est décrit dans `donnees/civ1/catalogue_fiches.json`.
Au lancement, la console indique le nombre de fiches chargées et les erreurs éventuelles.

## Export

Les fiches JSON ne sont pas des ressources importées : dans le préréglage d'export, ajouter
`*.json, *.md` au filtre « Fichiers non-ressources à inclure », sinon le jeu exporté sera vide.
