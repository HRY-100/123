# Rapport d'intervention I-00-03 — Socle de tests

Date : 10 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2). Révision 17.

## 1. Objet

Mettre en place les outils de test prévus par le plan de tests (document 08) avant toute modification du jeu : une ville de référence reproductible, des fonctions de forçage, la vérification des invariants et un contrôle automatique du code.

## 2. État initial et point de restauration

- Point de départ : commit `9719de3`, étiquette `I-00-01` (dépôt git local, sans dépôt distant).
- Aucun fichier du jeu (`bench/`) n'a été modifié. Seuls des fichiers neufs ont été ajoutés dans `outils/tests/`.
- Retour arrière : supprimer les 5 fichiers ci-dessous, ou revenir à l'étiquette `I-00-01`.

## 3. Fichiers créés

1. `outils/tests/ville_ref.gd` : construit la ville de référence (graine 77, 3 000 habitants créés, 900 000 d'argent, chantiers terminés). Donne toujours la même ville pour la même graine.
2. `outils/tests/forcer.gd` : fait avancer d'un ou plusieurs jours, et force une faillite, des dégâts, un impôt ou un montant d'argent. Passe par les fonctions existantes du jeu quand elles existent.
3. `outils/tests/invariants.gd` : liste des 12 invariants (INV-01 à INV-12). 6 sont actifs aujourd'hui, les 6 autres seront activés par l'intervention qui crée ce qu'ils vérifient.
4. `outils/tests/controle_code.py` : 9 règles de contrôle du code (C-01 à C-09). Toutes inactives aujourd'hui ; chacune deviendra bloquante à l'intervention qui la corrige.
5. `outils/tests/test_socle.gd` : test qui utilise les quatre outils.

## 4. Invariants

Actifs : INV-02 (ménages cohérents), INV-04 (lieux de travail et leurs compteurs), INV-06 (logements, incidents et arrêts de bus sur une case valide), INV-07 (identifiants dans les bornes), INV-08 (âge des données ≤ 2), INV-09 (valeurs dans leurs bornes : santé, suie, satisfaction, impôts 0 à 20, argent fini).

Inactifs, avec l'intervention qui les activera : INV-01 (I-02-02), INV-03 (I-03-01), INV-05 (I-01-06), INV-10 et INV-12 (I-01-05), INV-11 (I-07-02).

## 5. Comptes de départ du contrôle du code

Ces comptes décrivent le code actuel. Ils doivent tomber à zéro, règle par règle, au fil des interventions indiquées.

- C-01 écritures de l'argent hors grand livre (I-01-06) : 11 (les 9 connues plus 2 remises à zéro en nouvelle partie dans `game_scene.gd`).
- C-02 écritures de `bad` (I-01-09) : 8.
- C-03 appels à `_degrade` (I-01-09) : 3.
- C-04 écritures de `_mood` (I-07-02) : 5.
- C-05 écritures de `_residents` (I-02-02) : 7.
- C-06 lecture de l'état interne du trafic par `dispatch.gd` (I-01-10) : 3.
- C-07 tirages sur le générateur global dans la simulation (I-01-07) : 5, tous dans `missions.gd`.
- C-08 borne d'impôt à 25 (I-01-01) : 1 (`missions.gd:784`).
- C-09 organisme réel nommé dans un texte (I-01-01) : 1 (`missions.gd:699`).

## 6. Tests réellement exécutés

1. `python3 outils/tests/controle_code.py` : 0 règle active, 0 échec, code de sortie 0. Avec `--tous`, les comptes du §5. Journal : `journaux_I-00-03/controle_code.log`.
2. `test_socle.gd`, troisième lancement (version finale) : **15 réussis, 0 échec, code de sortie 0**. Journal : `journaux_I-00-03/test_socle.log`.
   - Ville construite : 1 392 bâtiments, 1 154 routes, 4 008 agents.
   - Aucun invariant actif en échec sur la ville neuve, puis chaque jour pendant 10 jours, puis après les forçages.
   - Forçages vérifiés : faillite, dégâts, impôt 12, impôt 30 ramené à 20 par le jeu, argent.
   - Contre-épreuve : trois erreurs introduites exprès (compteur de lieu faussé, ménage hors liste, impôt à 25) sont toutes détectées par le bon invariant, puis l'état est rétabli et redevient sans erreur.

Lancements précédents, gardés pour mémoire : le premier a échoué (3 agents seulement, car le nombre d'habitants restait à 0 ; corrigé dans `ville_ref.gd`) ; le deuxième a donné 11 sur 11, avant l'ajout de la contre-épreuve.

## 7. Non exécuté

- Les 12 tests existants n'ont pas été relancés : aucun fichier du jeu n'a changé depuis I-00-01.
- Rien n'a été mesuré sur le PC du propriétaire (c'est l'intervention I-00-02).

## 8. Limites connues

- `forcer.gd` avance les jours à la main ; il sera remplacé par l'horloge de simulation à I-01-02.
- `ville_ref.gd` et `forcer.gd` écrivent directement `_residents` et l'argent. C'est toléré en attendant I-02-02 et I-01-06.

## 9. Sauvegardes

Aucune donnée sauvegardée n'est touchée. Format inchangé (10).

## 10. Validation demandée

Valider I-00-03 permet de clore le lot L0 côté machine de travail. Il restera I-00-02, sur le PC du propriétaire.
