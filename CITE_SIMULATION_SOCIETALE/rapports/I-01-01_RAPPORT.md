# Rapport d'intervention I-01-01 — Corrections ponctuelles avérées

Date : 10-11 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

## 1. État initial et point de restauration

- Départ : commit `8627310` (lot L0 terminé), copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-01`. Retour arrière : `git checkout avant-I-01-01 -- bench/`.
- Défaut A11 reproduit avant correction : `Marshalls.raw_to_base64` sur un tableau vide affiche « Condition "ret.is_empty()" is true » (8 lignes dans le journal de `test_run` de la référence).

## 2. Modifications (2 fichiers du jeu, 2 outils de test)

1. `bench/missions.gd`, `_choose` : borne d'impôt d'un dilemme ramenée de 25 à 20, comme `_change_tax` (`city_life.gd:849`). Une ligne.
2. `bench/missions.gd`, `_dilemmas` : « Météo-France annonce 39 °C… » devient « Les prévisionnistes annoncent 39 °C… ». Le dilemme, ses choix et leurs effets sont inchangés.
3. `bench/citizens.gd`, `save_data` : les 8 appels `Marshalls.raw_to_base64` passent par une petite fonction `_b64` qui renvoie `""` pour un tableau vide sans appeler `Marshalls`. Pour un tableau non vide, le texte est identique (vérifié) ; une ville vide écrivait déjà `""` : **le format de sauvegarde ne change pas**, aucune migration.
4. `outils/tests/controle_code.py` : règles C-08 (borne 25) et C-09 (organisme réel) rendues bloquantes.
5. `outils/tests/test_i0101.gd` : nouveau test (T-GOV-08, T-SAV-14).

Aucune fonctionnalité retirée.

## 3. Risque sur les sauvegardes existantes

Nul. Le seul dilemme qui touche l'impôt le baisse de 2 points (`missions.gd:715`) et l'interface plafonne à 20 : aucune partie n'a pu dépasser 20. Les sauvegardes restent lues comme avant.

## 4. Tests réellement exécutés

- Contrôle du code : 2 règles actives (C-08, C-09), 0 échec.
- `test_i0101` : **10 réussis, 0 échec**, aucune ligne `raw_to_base64` dans le journal. Vérifie : ville vide sauvegardée sans erreur, tableaux écrits `""`, relecture correcte, `_b64` identique à `Marshalls` sur un tableau non vide, impôt plafonné à 20 par un dilemme (18 + 10 → 20), plancher à 0, plafond de l'interface à 20, invariants actifs, texte du dilemme corrigé et dilemme toujours présent.
- Contre-épreuve sur l'ancien code (modifications retirées le temps du test, puis remises) : 8 lignes d'erreur `raw_to_base64` réapparaissent et le test s'arrête faute de `_b64`. Le test détecte donc bien le défaut A11.
- Tests existants, comparés à la référence I-00-01 :
  - `test_etat` « TEST ETAT RÉUSSI » ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_socle` 15/15 ;
  - `test_run` « TEST FIN », **0 ligne d'erreur `raw_to_base64` au lieu de 8** ;
  - `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase45` 29/29 ;
  - `test_phase3b` : 25/26 lors d'un passage en parallèle avec `test_run` (montée dans le bus : 0 montée dans le temps imparti), puis **26/26 relancé seul**. Échec attribué à la charge de la machine (test sensible au temps), sans lien avec les fichiers modifiés.
- `test_compat` charge l'emplacement 3 écrit par le dernier `test_run` : 43 bâtiments au lieu de 38 parce que ce fichier n'est plus le même (réécrit le 10 déc.), chargement réussi.
- Non relancés : `test_input`, `test_ui`, `test_ui_rapide`, `test_audit` (interface et performance, non concernés par ces trois lignes).

Journaux : `rapports/journaux_I-01-01/`.

## 5. Critères d'acceptation (feuille de route)

- Aucun chemin au-delà de 20 : atteint (code et test).
- Sauvegarde d'une ville vide sans erreur dans la console : atteint.
- Tests existants verts : atteint (`test_phase3b` vert seul ; voir §4).

## 6. Validation demandée

Valider I-01-01. Intervention suivante prévue : I-01-02 (horloge et ordre quotidien fixe), dont la précondition « mesures de I-00-02 disponibles » n'est pas remplie (réserve du lot L0).
