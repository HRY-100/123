# Intervention I-00-01 — Point de référence et tests existants

Exécutée le 10 décembre 2026 sur la machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2), avec l'accord du propriétaire. **Aucun fichier du jeu n'a été modifié.**

## 1. État initial vérifié

- Archive `CITE-gestion-etat.zip` : SHA-256 `65006cbc0f73e2bc32c3229a4768620199a5aa301e874aecae8aa17b215d9b1d`, identique à la référence de la révision 17.
- Copie de travail `/home/user/CITE` comparée fichier par fichier au contenu de l'archive (618 fichiers) : **identique**. Seules différences : 11 images d'aperçu d'anciennes livraisons (`apercu_*.png`, `avant_apres_lot1.png`, `ui_3_parametres.png`, `ui_5_jeu.png` et leurs `.import`), absentes de l'archive et sans effet sur le jeu.

## 2. Point de restauration (P9-D2)

- Dépôt git **local**, sans dépôt distant, à la racine de `/home/user/CITE`.
- Fichiers exclus (`.gitignore`) : `.godot/` (cache d'import, recréé par Godot) et `*.zip` (archives des livraisons, conservées telles quelles à côté).
- Premier enregistrement `bc000fd`, étiquette `ref-rev17` : 648 fichiers (jeu de la révision 17, images d'aperçu, dossier de conception).
- Retour à ce point à tout moment : `git checkout ref-rev17`.

## 3. Tests exécutés

Lancés un par un, avec un journal écrit au fil de l'eau (`journaux_I-00-01/`). Comparaison avec la campagne du 9 décembre (`02_MATRICE_COUVERTURE.md`, §10).

| Test | Sortie | Durée | Résultat réellement observé (10 déc.) | 9 déc. | Écart |
|---|---|---|---|---|---|
| import | 0 | 8 s | Import réussi | — | — |
| test_compat | 0 | 8 s | Emplacement 3 chargé : 38 bâtiments, 112 routes | réussi | aucun |
| test_etat | 0 | 12 s | « TEST ETAT RÉUSSI », mêmes vérifications | 11 / 11 | aucun |
| test_menages | 0 | 23 s | 20 réussis, 0 échec | 20 / 20 | aucun |
| test_phase2 | 0 | 17 s | 18 réussis, 0 échec | 18 / 18 | aucun |
| test_phase3 | 0 | 51 s | 19 réussis, 0 échec | 19 / 19 | aucun |
| test_phase3b | 0 | 50 s | 26 réussis, 0 échec | 26 / 26 | aucun |
| test_phase45 | 0 | 51 s | 29 réussis, 0 échec | 29 / 29 | aucun |
| test_run | 0 | 156 s | Partie complète jusqu'à « TEST FIN » | idem | aucun |
| test_audit | 0 | 47 s | Mesures (§4), sans verdict | idem | bruit de mesure |
| test_input (sans affichage) | 1 | 16 s | 23 réussis, 15 échecs (fenêtre de 64 × 64 du mode sans affichage) | idem | aucun |
| test_input (fenêtre 1920 × 1080, Xvfb, opengl3) | 0 | 193 s | **38 réussis, 0 échec, en un seul passage** | 38 / 38 en deux passages | aucun |
| test_ui_rapide | 0 | 5 s | 3 captures impossibles (pas de rendu sans carte graphique) : non concluant | idem | aucun |
| test_ui | 0 | 23 s | 261 boutons, 0 sans action ; 25 captures non vérifiées (même cause) | idem | aucun |

## 4. Mesures (test_audit, machine de travail)

| Mesure | 10 déc. | 9 déc. |
|---|---|---|
| Ville : bâtiments, logements, emplois, agents | 1 392 ; 9 042 ; 7 082 ; 9 033 | 1 392 ; 9 042 ; 7 082 ; 9 034 |
| Agents, 1/8 par image | 0,49 ms | 0,52 ms |
| Effets, 8 étapes | 1,8 / 2,4 / 1,8 / 3,8 / 4,1 / 2,2 / 2,8 / 1,6 ms | 1,7 / 2,4 / 1,8 / 3,9 / 4,1 / 2,1 / 3,1 / 1,8 ms |
| `_compute_stats` | 2,1 ms | 2,2 ms |
| `_end_of_day` | 12,7 ms | 12,5 ms |
| `_end_of_month` | 3,7 ms | 3,6 ms |
| Gestion `_refresh` | 25,4 ms | 26,0 ms |
| Véhicules simulés | 182 | 169 |
| Mémoire statique | 204 Mo | 204 Mo |
| Nœuds | 2 738 | 2 736 |

Les écarts (moins de 10 %) relèvent du bruit de mesure et des tirages non reproductibles de la révision 17 (générateurs non sauvegardés, `07_01` §5).

Démarrage en fenêtre virtuelle : 17,4 s, dont 9,2 s de terrain (objectif interne du jeu : moins de 15 s). Mesure faite sans carte graphique, non représentative du PC du propriétaire.

## 5. Critères d'acceptation (`09_FEUILLE_DE_ROUTE.md`, I-00-01)

- Résultats identiques au 9 décembre : **atteint**.
- Point de restauration créé : **atteint**.
- Rapport, journaux et point de restauration livrés : **atteint**.

## 6. Non fait dans cette intervention

- Captures d'écran et temps de la carte graphique : intervention I-00-02, sur le PC du propriétaire.
- Socle de tests v11 : intervention I-00-03.
