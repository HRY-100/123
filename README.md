# Age Of Serenity

**Age Of Serenity** est un jeu de stratégie en temps réel développé avec **Godot 4.7**. Il reprend la simulation sociale et urbaine de CITÉ, puis la fait évoluer de la Préhistoire à l'ère moderne.

Version du projet : `age-of-serenity_v0.6`.

## État actuel

Le dépôt contient les systèmes jusqu'à l'Âge VI et une proposition d'entrée dans l'Âge VII.

- **Âge I** : camp, ressources, routes, bâtiments, recherches, élevage, agriculture et passage au village.
- **Âge II** : village néolithique, métiers, poterie, tissage, bateaux, chariots, palissade et combats.
- **Âge III** : cité antique, zones agricole et résidentielle, marché, temple, aqueduc, remparts, ponts, caravanes et armée.
- **Âge IV** : crise et reconstruction médiévale, ateliers, université, domaines, ports, commerce, armée et fortifications.
- **Âge V** : ville de la Renaissance, fer, fabriques, galions, banque, contrats, paysannerie et armée moderne précoce.
- **Âge VI** : ville industrielle, charbon, acier, pétrole, électricité, trains, hôpitaux, écoles, zone de bureaux et équipes municipales.
- **Âge VII** : passage, monuments et transformation urbaine documentés dans le dépôt ; à valider.

Les Âges VIII à XII ne sont pas encore implémentés.

Les parties d'Age Of Serenity sont séparées de celles de CITÉ et utilisent leur propre dossier de données utilisateur.

## Fonctionnalités principales

- Quatre ressources : nourriture, énergie, matériaux et argent, dont les formes évoluent avec les âges.
- Construction par routes, chantiers, zonage, bâtiments autonomes et ressources liées aux zones.
- Population, ménages, emplois, logements, déplacement, économie, services, secours et gestion municipale hérités de CITÉ.
- Campagne de progression en douze âges, dont les six premiers sont actuellement intégrés.
- Interface adaptée à l'âge en cours : accueil, Cadran, Carte vivante et thèmes visuels.
- Choix du monde sur une planète avant le début de la partie.
- Sauvegardes JSON avec migrations de versions.
- Musiques, animations, modèles 3D par âge et environnement de test automatisé.
- Mode de test en partie réelle : mesures de performances et de chargement, plus scénarios d'incident volontaires.

## Prérequis

- Godot **4.7**.
- Windows recommandé pour jouer ou exporter.
- Linux utilisable pour le développement, les tests headless et les sondes.

Le projet utilise notamment **Terrain3D** pour le sol et les fleurs, et **SimpleGrassTextured** pour les touffes d'herbe animées, déjà présents dans `addons/`.

## Lancer le jeu

Depuis Godot :

1. Ouvrez le fichier `project.godot`.
2. Laissez Godot terminer l'import initial des ressources.
3. Lancez le projet avec **F5**.

Depuis la ligne de commande :

```bash
godot --headless --path . --editor
godot --path .
```

Sous Windows, utilisez l'exécutable Godot disponible ou exportez directement avec :

```powershell
godot.exe --path . --editor
godot.exe --path .
```

La scène principale est `bench/accueil/accueil.tscn`.

## Export Windows

Le profil `Windows Desktop` est configuré dans `export_presets.cfg`.

Dans Godot : **Projet > Exporter > Windows Desktop > Exporter le projet**.

L'export habituel produit `export/AgeOfSerenity.exe`.

## Tests automatisés

La série lance plusieurs essais Godot en parallèle. Chaque lancement utilise un dossier de données isolé ; les sauvegardes du joueur ne sont pas modifiées.

Depuis Linux ou la ligne de commande :

```bash
godot --headless --path . -s res://outils/tests/lancer_serie.gd
```

Pour limiter la série :

```bash
godot --headless --path . -s res://outils/tests/lancer_serie.gd -- test_zones
godot --headless --path . -s res://outils/tests/lancer_serie.gd -- test_age4 raid
```

Un lancement précis peut aussi être lancé directement :

```bash
godot --headless --path . -s res://outils/tests/test_age6.gd
godot --headless --path . -s res://outils/tests/test_bureaux.gd
godot --headless --path . -s res://outils/tests/test_equipes.gd
```

Sous Windows, double-cliquez `MENU_TESTS.bat` pour accéder au menu de tests complet.

Dans le jeu, l'**Environnement de test** est disponible depuis l'accueil avec **F9** puis le bouton **Tout vérifier**.
Dans une ville normale, **Échap > Outils de test > Mode test en jeu réel** mesure la partie en cours et enregistre un rapport dans `user://tests_reels/`. Les scénarios déclenchés ont les conséquences normales du jeu et peuvent être sauvegardés.

## Structure du dépôt

- `bench/` : moteur de jeu, simulation, interface, sauvegardes, villes, camp, planètes et âges.
- `outils/tests/` : essais automatisés, sondes, benchmarks et lancer de série.
- `outils/blender/` : scripts de génération des modèles 3D.
- `addons/` : plugins Godot incluant Terrain3D et SimpleGrassTextured.
- `modeles/` : modèles 3D versionnés.
- `textures/` : textures PBR et autres ressources graphiques.
- `musiques/` : pistes utilisées par les écrans et les âges.
- `docs/` : cahiers des âges, architecture, audit technique, charte visuelle et registres.
- `CITE_SIMULATION_SOCIETALE/` : documentation détaillée héritée de CITÉ.

## Documentation

- `LISEZ-MOI.md` : historique détaillé des fonctionnalités et procédures utilisateur.
- `docs/AGE_OF_SERENITY.md` : spécifications des âges et des nouvelles fonctionnalités.
- `docs/ARBRE_DES_AGES.md` : arbre complet prévu de douze âges.
- `docs/PASSAGE_DES_AGES.md` : conditions de passage entre les âges.
- `docs/CHARTE_VISUELLE.md` : règles graphiques, thèmes et modèles.
- `docs/AUDIT_TECHNIQUE_PHASE0.md` : audit historique de la base CITÉ.
- `docs/GUIDE_VERSION_CANDIDATE.md` : fonctionnalités sociales et simulationnelles de CITÉ.
- `docs/REGISTRE_DONNEES.md` : organisation des données du jeu.

## Sauvegardes

Les parties sont enregistrées dans le dossier de données utilisateur de Godot.

- Windows : `%APPDATA%\Godot\app_userdata\Age Of Serenity\`
- Linux : `$XDG_DATA_HOME/godot/app_userdata/Age Of Serenity/`

Les anciennes sauvegardes CITÉ ne sont pas chargées automatiquement : les jeux des deux projets sont séparés.
