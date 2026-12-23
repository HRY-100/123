# CITÉ — Phase 9 : feuille de route définitive

Rédigé le 10 décembre 2026. Base : révision 17 (`CITE-gestion-etat.zip`, format de sauvegarde 10) et décisions validées des phases 1 à 8. La liste complète des décisions est dans `ETAT_CONTINUITE.md`.

Notation : `fichier.gd:ligne` = vérifié dans la révision 17 ; (nouveau) = fichier ou fonction à créer ; [PI] = valeur ou estimation à confirmer ; [DÉC] = point de décision (§6).

Ce document ne modifie rien. **Le développement ne commence qu'après la validation finale du propriétaire**, puis intervention par intervention, chacune validée explicitement avant la suivante (§15 du prompt maître).

---

## 1. Règles communes à toutes les interventions

### 1.1 Cycle obligatoire (§15 du prompt maître)

1. État initial : version de départ notée, 12 tests existants relancés.
2. Point de restauration avant toute modification [DÉC P9-D2].
3. Modification ciblée : pas de remplacement d'un script entier quand une modification locale suffit. Les anciennes fonctions restent en place comme enveloppes jusqu'à la fin de la transition (architecture §11).
4. Vérification statique : ouverture du projet sans erreur, `controle_code.py` (nouveau, phase 8 §5).
5. Tests unitaires de l'intervention.
6. Tests d'intégration de l'intervention.
7. Non-régression : les 12 tests existants (`08_PLAN_DE_TESTS.md` §1) et les invariants INV-01 à INV-12.
8. Sauvegardes : chargement des sauvegardes de référence (formats 1 à 10 et formats intermédiaires déjà livrés), puis sauvegarde et rechargement.
9. Rapport de résultats : tests exécutés et résultats réellement observés, recopiés dans `08_PLAN_DE_TESTS.md` §8.
10. Validation explicite du propriétaire.

### 1.2 Conditions générales de passage à l'intervention suivante

Elles s'appliquent à toutes les interventions. Chaque fiche ajoute les siennes en rubrique 12.
- Critères d'acceptation de l'intervention tous atteints (décision P8-D2).
- Aucun test existant en échec, sauf mise à jour justifiée dans la même intervention.
- Rapport livré, puis validation explicite. **Le silence ne vaut pas validation.**

### 1.3 Ce qui ne change pas

- Le moteur (Godot 4.7.2) et la chaîne `game` (bench_scene → … → game_scene) : elle ne grossit plus, et ses fonctions délèguent aux nouveaux modules (architecture §3).
- Les fonctionnalités opérationnelles de la révision 17 : construction, trafic à agents, bus, secours, réseaux, Flânerie, interface. Aucune n'est supprimée sans autorisation.
- Les interventions portent seulement sur la simulation. Le rendu n'est touché que pour l'affichage des nouvelles données (vues, fiches, Gestion).

### 1.4 Échelles d'évaluation

| Critère | Échelle |
|---|---|
| Criticité technique | Haute (bloque d'autres interventions ou corrige un défaut avéré) / Moyenne / Basse |
| Importance fonctionnelle | Haute (exigence centrale du cahier des charges) / Moyenne / Basse |
| Risque de régression | Élevé (touche des données lues par 5 modules ou plus) / Moyen / Faible |
| Coût [PI] | S : ≤ 1 jour ; M : 2 à 4 jours ; L : 5 à 10 jours de développement, tests compris |
| Gain pour la simulation | Fort / Moyen / Faible |
| Priorité | P0 bloquant ; P1 fondamental ; P2 important ; P3 amélioration |

---

## 2. Vue d'ensemble

### 2.1 Lots (ordre du cahier des charges §12 et §16, plus un lot pour la carte)

```mermaid
flowchart LR
  L0[L0 Référence] --> L1[L1 Données communes]
  L1 --> L2[L2 Démographie]
  L2 --> L3[L3 Économie]
  L3 --> L4[L4 Logement]
  L4 --> L5[L5 Services]
  L5 --> L6[L6 Mobilité]
  L6 --> L7[L7 Social et environnement]
  L7 --> L8[L8 Gouvernance]
  L8 --> L9[L9 Stabilisation]
  L9 --> L10[L10 Création de carte]
```

La gouvernance arrive après les autres dimensions : ses décisions doivent agir sur des systèmes qui fonctionnent déjà (cahier des charges §16). Le grand livre, dont tout dépend, est livré dès L1.

### 2.2 Tableau de classement

| ID | Intervention | Crit. | Import. | Dépend de | Régr. | Coût | Gain | Prio. |
|---|---|---|---|---|---|---|---|---|
| I-00-01 | Point de référence et tests existants | Haute | Moyenne | — | Faible | S | Faible | P0 |
| I-00-02 | Mesures sur le PC du propriétaire | Haute | Moyenne | I-00-01 | Faible | S | Faible | P0 |
| I-00-03 | Socle de tests v11 | Haute | Moyenne | I-00-01 | Faible | M | Moyen | P0 |
| I-01-01 | Corrections ponctuelles avérées | Moyenne | Moyenne | I-00-03 | Faible | S | Moyen | P1 |
| I-01-02 | Horloge et ordre quotidien fixe | Haute | Haute | I-00-03 | Élevé | L | Fort | P0 |
| I-01-03 | Calendrier réel et proratisation | Haute | Moyenne | I-01-02 | Moyen | M | Moyen | P0 |
| I-01-04 | Registre et identifiants stables | Haute | Haute | I-01-02 | Élevé | L | Fort | P0 |
| I-01-05 | Bus d'événements | Haute | Haute | I-01-02, I-01-04 | Moyen | M | Fort | P0 |
| I-01-06 | Grand livre | Haute | Haute | I-01-05 | Élevé | M | Fort | P0 |
| I-01-07 | Générateurs aléatoires par système | Haute | Moyenne | I-01-02 | Faible | S | Moyen | P0 |
| I-01-08 | Sauvegarde v11 : format, écriture atomique, migrations | Haute | Haute | I-01-03 à 07 | Élevé | L | Fort | P0 |
| I-01-09 | État des bâtiments : `hp` et `occ`, retrait de `bad` | Haute | Haute | I-01-05, I-01-08 | Élevé | M | Fort | P0 |
| I-01-10 | Instantané du trafic (A9) | Haute | Moyenne | I-01-02 | Moyen | S | Moyen | P1 |
| I-01-11 | Sauvegarde automatique et fenêtre réduite | Moyenne | Moyenne | I-01-08 | Faible | S | Moyen | P1 |
| I-02-01 | Personnes datées | Haute | Haute | L1 | Moyen | M | Fort | P1 |
| I-02-02 | Ménages pondérés et population unique | Haute | Haute | I-02-01 | Élevé | L | Fort | P1 |
| I-02-03 | Naissances, vieillissement, décès | Moyenne | Haute | I-02-02 | Moyen | M | Fort | P1 |
| I-02-04 | Formation et séparation des ménages | Moyenne | Haute | I-02-03 | Moyen | M | Fort | P1 |
| I-02-05 | Arrivées et départs par ménage | Haute | Haute | I-02-02 | Élevé | M | Fort | P1 |
| I-03-01 | Entreprises et postes par niveau | Haute | Haute | L2 | Élevé | L | Fort | P1 |
| I-03-02 | Recrutement et licenciement par l'entreprise | Haute | Haute | I-03-01 | Élevé | M | Fort | P1 |
| I-03-03 | Fermeture différée et reprise des locaux | Haute | Haute | I-03-02 | Moyen | M | Fort | P1 |
| I-03-04 | Budget des ménages, consommation, stocks | Moyenne | Haute | I-03-02 | Moyen | L | Fort | P2 |
| I-03-05 | Fiscalité des entreprises sur le chiffre d'affaires | Moyenne | Moyenne | I-03-04 | Moyen | S | Moyen | P2 |
| I-04-01 | Logements typés et baux | Haute | Haute | L3 | Élevé | L | Fort | P1 |
| I-04-02 | Parcours de précarité et foyers | Moyenne | Haute | I-04-01 | Moyen | M | Fort | P1 |
| I-04-03 | Choix du logement et valeur foncière | Moyenne | Moyenne | I-04-01 | Moyen | M | Moyen | P2 |
| I-04-04 | Usure, abandon, condamnation, démolition | Moyenne | Haute | I-04-01 | Moyen | M | Fort | P1 |
| I-05-01 | Carte d'accès par le réseau | Moyenne | Haute | L4 | Moyen | M | Fort | P1 |
| I-05-02 | Institutions, effectifs, files d'attente | Haute | Haute | I-05-01 | Élevé | L | Fort | P1 |
| I-05-03 | Santé individuelle et malaises | Moyenne | Haute | I-05-02 | Moyen | M | Fort | P2 |
| I-05-04 | Programmes d'aide | Moyenne | Haute | I-05-02 | Moyen | M | Fort | P1 |
| I-05-05 | Pannes de réseau et secours plafonnés | Basse | Moyenne | I-05-02 | Moyen | M | Moyen | P2 |
| I-06-01 | Voitures des ménages et choix de mode | Moyenne | Haute | L5 | Élevé | L | Fort | P1 |
| I-06-02 | Lignes : tarif, bus par ligne, correspondance | Basse | Moyenne | I-06-01 | Moyen | M | Moyen | P2 |
| I-06-03 | Congestion par quartier et nouveaux motifs | Basse | Moyenne | I-06-01, I-01-10 | Moyen | M | Moyen | P2 |
| I-06-04 | Logistique reliée aux stocks | Basse | Moyenne | I-03-04, I-06-01 | Moyen | M | Moyen | P2 |
| I-07-01 | Satisfaction en sept dimensions | Moyenne | Haute | L6 | Élevé | M | Fort | P1 |
| I-07-02 | Liens, préférences, plaintes, tensions | Basse | Haute | I-07-01 | Moyen | L | Fort | P2 |
| I-07-03 | Bibliothèque, salle des fêtes, maison des associations | Basse | Moyenne | I-07-02 | Faible | M | Moyen | P3 |
| I-07-04 | Climat simulé (A7) | Moyenne | Moyenne | I-01-03 | Faible | M | Moyen | P1 |
| I-07-05 | Air persistant, bruit, sols, eau | Moyenne | Haute | I-07-04 | Moyen | L | Fort | P2 |
| I-07-06 | Épisodes extrêmes et exposition | Basse | Moyenne | I-07-05, I-05-03 | Moyen | M | Moyen | P2 |
| I-08-01 | Budget en sections, tranches, fiscalité différée | Haute | Haute | L7 | Moyen | M | Fort | P1 |
| I-08-02 | Politiques municipales et dilemmes | Moyenne | Haute | I-08-01 | Moyen | L | Fort | P1 |
| I-08-03 | Administration, opinion, crises, tutelle, fin de partie | Moyenne | Haute | I-08-02 | Moyen | L | Fort | P1 |
| I-08-04 | Vie politique et élections | Basse | Haute | I-08-03 | Faible | L | Fort | P2 |
| I-09-01 | Rattrapage d'absence | Basse | Moyenne | L8 | Moyen | M | Moyen | P2 |
| I-09-02 | Équilibrage et tests de simulation | Haute | Haute | L8 | Moyen | L | Fort | P1 |
| I-09-03 | Performances sur le PC du propriétaire | Haute | Moyenne | I-09-02 | Moyen | M | Moyen | P1 |
| I-09-04 | Version candidate | Haute | Haute | I-09-01 à 03 | Faible | S | Moyen | P0 |
| I-10-01 | Mode de création de carte | Basse | Moyenne | I-09-04 | Faible | L | Faible | P3 |

Total estimé [PI] : 52 interventions, dont 8 S, 28 M et 16 L, soit de 145 à 280 jours de développement, tests compris. C'est une estimation à affiner après L1, qui servira d'étalon.

---

## 3. Lot L0 — Référence

### I-00-01 — Point de référence et tests existants
1. **Identifiant :** I-00-01. P0.
2. **Objectif :** figer l'état de départ et prouver que les 12 tests existants passent sur la copie de travail.
3. **Fichiers concernés :** aucun fichier source ; `outils/tests/*.gd` (lecture et exécution).
4. **Fonctions concernées :** aucune.
5. **Modifications prévues :** aucune. Archive de la révision 17 vérifiée par son empreinte (`65006cbc…d9b1d`), point de restauration créé [DÉC P9-D2], 12 tests relancés.
6. **Préconditions :** validation finale du dossier ; Godot 4.7.2 disponible.
7. **Dépendances :** aucune.
8. **Risques :** exécution interrompue (déjà arrivé) ; parade : un test à la fois, avec un journal écrit au fil de l'eau.
9. **Tests :** les 12 tests de `08_PLAN_DE_TESTS.md` §1.
10. **Critères d'acceptation :** résultats identiques au 9 décembre (11 réussis sans affichage, `test_input` 38 / 38 en fenêtre 1920 × 1080).
11. **Livrable :** rapport de référence, journaux, point de restauration.
12. **Passage :** validation du rapport.

### I-00-02 — Mesures sur le PC du propriétaire
1. **Identifiant :** I-00-02. P0.
2. **Objectif :** obtenir les mesures de référence sur la machine cible (i5-9300H, GTX 1050 Ti) : rendu, simulation, captures d'interface.
3. **Fichiers concernés :** `outils/tests/test_audit.gd`, `test_ui.gd`, `test_ui_rapide.gd`, `bench/perf_logger.gd` (exécution seulement).
4. **Fonctions concernées :** aucune.
5. **Modifications prévues :** aucune. Le propriétaire lance le jeu exporté pour Windows et les tests indiqués, avec des instructions pas à pas fournies.
6. **Préconditions :** I-00-01.
7. **Dépendances :** disponibilité du propriétaire et de son PC.
8. **Risques :** mesures non reproductibles ; parade : même ville de référence, même résolution, même préréglage de qualité.
9. **Tests :** `test_audit`, captures de `test_ui` (25) et `test_ui_rapide` (3), temps GPU par image (risque R4), profils de 1 000, 10 000 et 25 000 habitants (cahier des charges §13.2).
10. **Critères d'acceptation :** CSV de mesures reçus ; captures lisibles ; valeurs de référence notées dans `07_02_PERFORMANCES.md` à la place des [PI] concernés.
11. **Livrable :** rapport de mesures de référence (étalon L0, cahier des charges §13.3).
12. **Passage :** validation du rapport. I-00-03 peut être mené en parallèle.

### I-00-03 — Socle de tests v11
1. **Identifiant :** I-00-03. P0.
2. **Objectif :** créer les outils communs du plan de tests, sans toucher au jeu.
3. **Fichiers concernés :** `outils/tests/ville_ref.gd`, `outils/tests/forcer.gd`, `outils/tests/invariants.gd`, `outils/tests/controle_code.py` (tous nouveaux).
4. **Fonctions concernées :** `check(nom, condition, détail)` (forme de `test_etat.gd`) ; `ville_ref.build(graine)` ; `invariants.check_all(game)` ; règles de recherche de `controle_code.py`.
5. **Modifications prévues :**
   - ville de référence construite par `_diag._auto_city()` avec une graine fixe ;
   - invariants INV-01 à INV-12 écrits pour l'état actuel, ceux qui n'ont pas encore d'objet étant désactivés ;
   - contrôles du code activables un par un.
6. **Préconditions :** I-00-01.
7. **Dépendances :** aucune dans le jeu.
8. **Risques :** invariants faux sur la révision 17 (par exemple INV-01 avec les groupes) ; parade : chaque invariant porte le lot qui l'active.
9. **Tests :** le socle tourne sur la révision 17 et y vérifie les invariants actifs.
10. **Critères d'acceptation :** invariants actifs verts sur la révision 17 ; contrôles actifs verts ; aucun fichier de `bench/` modifié.
11. **Livrable :** les 4 fichiers et un rapport.
12. **Passage :** validation.

---

## 4. Lot L1 — Données communes (P0)

À la fin de L1 : le jeu se comporte comme la révision 17 du point de vue du joueur. Seules exceptions : le calendrier réel, la sauvegarde sûre et l'état des bâtiments. Les fondations sont en place.

### I-01-01 — Corrections ponctuelles avérées
1. **Identifiant :** I-01-01. P1.
2. **Objectif :** corriger trois défauts constatés qui ne dépendent d'aucune fondation.
3. **Fichiers concernés :** `bench/missions.gd`, `bench/citizens.gd`.
4. **Fonctions concernées :** `_choose` (`missions.gd:762`, borne d'impôt l. 784) ; `_dilemmas` (`missions.gd:679`, texte l. 699) ; `save_data` (`citizens.gd:1079`, l. 1093).
5. **Modifications prévues :**
   - borne d'impôt à 20, comme `_change_tax` (`city_life.gd:849`) ;
   - texte du dilemme « canicule » sans nom d'organisme réel ;
   - tableaux vides écrits `""` sans appel à `Marshalls` (A11).
6. **Préconditions :** I-00-03.
7. **Dépendances :** aucune.
8. **Risques :** faible ; un dilemme dont l'effet poussait l'impôt à 25 voit son effet plafonné.
9. **Tests :** T-GOV-08 ; T-SAV-14 ; `test_run`, `test_etat`.
10. **Critères d'acceptation :** aucun chemin au-delà de 20 ; sauvegarde d'une ville vide sans erreur dans la console ; tests existants verts.
11. **Livrable :** correctif et rapport.
12. **Passage :** validation.

### I-01-02 — Horloge et ordre quotidien fixe
1. **Identifiant :** I-01-02. P0.
2. **Objectif :** un seul ordonnanceur du temps simulé, qui appelle les traitements quotidiens et mensuels dans l'ordre de la phase 6 (§2). Les étapes du jour sont réparties sur plusieurs images (P7-D5).
3. **Fichiers concernés :** `bench/sim_clock.gd` (nouveau), `bench/game_scene.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `game_scene._process` (`game_scene.gd:191` ; déclenchement des effets l. 234-243 ; `_eco_due` l. 247-252) ; `city_life._end_of_day` (`city_life.gd:191`) ; `_month_update` (`city_life.gd:223`) ; abonnés existants `economy.on_day` (`economy.gd:160`), `citizens.on_day` (`citizens.gd:514`), `fleet.on_day` (`fleet.gd:644`), `dispatch.on_day` (`dispatch.gd:540`), `missions.on_day` (`missions.gd:425`), `events.weekly_summary` (`events.gd:145`).
5. **Modifications prévues :**
   - `sim_clock.gd` avec `advance(sim_dt)`, `subscribe(cadence, priorité, callable)`, budget de 6 ms par image [PI] et `run_days(n)` pour les tests ;
   - `_end_of_day` devient une suite d'abonnements aux priorités de la phase 6 ;
   - `_eco_due` disparaît ;
   - **aucune règle métier ne change**.
6. **Préconditions :** I-00-03 ; mesures de I-00-02 disponibles.
7. **Dépendances :** —
8. **Risques :** élevé. L'ordre change légèrement : l'économie passe avant les ménages, ce qui est déjà le cas en pratique grâce au report de `_eco_due`. Effets à × 8. Parade : comparaison des journaux sur 30 jours avec la révision 17, à tolérance près.
9. **Tests :** T-INT-10 (ordre de livraison), T-PERF-02 ; `test_run`, `test_phase2`, `test_phase3`, `test_phase45`.
10. **Critères d'acceptation :** indicateurs de la ville de référence après 30 jours à ± 2 % de la révision 17 ; aucune image avec plus de 6 ms d'étapes d'horloge ; même résultat à × 1 et à × 8.
11. **Livrable :** `sim_clock.gd`, modifications, rapport de comparaison.
12. **Passage :** validation ; L1 continue avec I-01-03, I-01-04 et I-01-07, dans cet ordre.

### I-01-03 — Calendrier réel et proratisation
1. **Identifiant :** I-01-03. P0.
2. **Objectif :** appliquer le modèle de temps du 10 décembre : vrais mois de 28 à 31 jours, semaine de 7 jours, date affichée sans année, flux quotidiens proratisés (manque M2).
3. **Fichiers concernés :** `bench/sim_clock.gd`, `bench/city_life.gd`, `bench/city_data.gd`, `bench/game_ui.gd` (affichage de la date).
4. **Fonctions concernées :** `_end_of_day` (`city_life.gd:193` : division par `DAYS_PER_MONTH`) ; `_month_update` (`city_life.gd:223`, `_month_index` l. 225) ; `DAYS_PER_MONTH` (`city_data.gd:68`), qui devient la longueur du mois courant.
5. **Modifications prévues :**
   - table des 12 mois ; `clock.month_index` et `clock.month_start_day` ;
   - division quotidienne par la longueur du mois en cours ;
   - année de vie de 3 jours (constante `DEMO_YEAR_DAYS`, utilisée à partir de L2).
6. **Préconditions :** I-01-02.
7. **Dépendances :** I-01-02.
8. **Risques :** échéances mensuelles (prêts, contrats) déplacées ; parade : test du passage d'un mois de 30 jours à février.
9. **Tests :** T-SAV-10 ; unitaires du calendrier.
10. **Critères d'acceptation :** total mensuel des flux identique quelle que soit la longueur du mois ; aucune échéance perdue ni doublée ; date affichée correcte sur 12 mois.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

### I-01-04 — Registre et identifiants stables
1. **Identifiant :** I-01-04. P0.
2. **Objectif :** des identifiants stables, jamais réutilisés, pour les bâtiments, les personnes et les ménages (`07_01` §3).
3. **Fichiers concernés :** `bench/registry.gd` (nouveau), `bench/city_build.gd`, `bench/citizens.gd`, `bench/households.gd`, `bench/game_scene.gd`.
4. **Fonctions concernées :** création des bâtiments dans `city_build` ; `_remove_building` (`city_build.gd:796`) ; `households.add` (`households.gd:86`), `remove` (`households.gd:143`) ; `_add_agent` (`citizens.gd:365`), `_remove_agent` (`citizens.gd:454`), `_remove_household` (`citizens.gd:442`) ; `_load` (`game_scene.gd:832`, renumérotation l. 905-910).
5. **Modifications prévues :**
   - `registry.new_id(kind)` ;
   - colonnes `pid` et `hid`, avec tables `id → indice` mises à jour par les fonctions de retrait ;
   - `bid` = clé de `_bld`, conservée au chargement des sauvegardes de format 11 et plus.
6. **Préconditions :** I-01-02.
7. **Dépendances :** —
8. **Risques :** élevé ; neuf modules lisent `_bld`. Parade : la clé reste un entier, seul son mode d'attribution change.
9. **Tests :** INV-07 ; T-DEM-06 (partie identifiants) ; `test_menages`, `test_etat`.
10. **Critères d'acceptation :** aucun identifiant réutilisé sur 360 jours ; tables `id → indice` exactes après 10 000 retraits aléatoires.
11. **Livrable :** `registry.gd`, modifications, rapport.
12. **Passage :** validation.

### I-01-05 — Bus d'événements
1. **Identifiant :** I-01-05. P0.
2. **Objectif :** `events.gd` devient le bus des systèmes : format kind / day / src / ids / vals / cause / text (architecture §5.2), livraison selon P6-D2, file du lendemain.
3. **Fichiers concernés :** `bench/events.gd`, `bench/sim_clock.gd`.
4. **Fonctions concernées :** `post` (`events.gd:74`, conservée, compatible) ; `emit_record(rec)` (nouveau) ; `subscribe(kind, priorité, callable)` (nouveau) ; `begin_batch` / `end_batch` (existants).
5. **Modifications prévues :**
   - enregistrement numéroté ;
   - livraison le jour même aux abonnés de priorité supérieure, le lendemain aux autres ;
   - idempotence par identifiant d'événement ;
   - le journal affiché continue de lire `entries`.
6. **Préconditions :** I-01-02, I-01-04.
7. **Dépendances :** —
8. **Risques :** cascades ; parade : file vidée à la fin de chaque étape, profondeur de propagation bornée [PI : 3].
9. **Tests :** T-INT-10, INV-10, INV-12.
10. **Critères d'acceptation :** un événement publié à la priorité 40 est reçu le jour même par 45 et le lendemain par 20 ; aucun événement traité deux fois ; journal à l'écran inchangé.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

### I-01-06 — Grand livre
1. **Identifiant :** I-01-06. P0.
2. **Objectif :** `ledger.gd` devient le seul écrivain de la caisse, avec des catégories et un facteur d'échelle unique `ECHELLE_EUROS` (manque M4).
3. **Fichiers concernés :** `bench/ledger.gd` (nouveau) ; écrivains actuels de `_money` : `city_life.gd:193, 521, 863`, `dispatch.gd:439`, `missions.gd:772`, `game_scene.gd:556, 568`, `city_data.gd:1116`, `diagnostics.gd:360`.
4. **Fonctions concernées :** `_pay` (`game_scene.gd:562`, et `city_build.gd:2388`), qui devient une enveloppe ; `_reward` (`city_data.gd:1115`) ; `_take_loan` (`city_life.gd:858`) ; `_month_update` (`city_life.gd:223`) ; `_theft_loss` (`dispatch.gd:434`) ; `_choose` (`missions.gd:762`).
5. **Modifications prévues :**
   - `post(catégorie, montant, cause)` ;
   - `close_month()` ;
   - historique de 24 mois [PI] ;
   - tous les écrivains passent par `post` ; `_money` reste lisible.
6. **Préconditions :** I-01-05.
7. **Dépendances :** —
8. **Risques :** élevé ; oublier un écrivain. Parade : contrôle du code « aucune écriture de `_money` hors `ledger.gd` et du chargement ».
9. **Tests :** T-GOV-06, INV-05 ; `test_run` (bilan mensuel à ± 0,1 %).
10. **Critères d'acceptation :** Σ des écritures = variation du solde chaque jour ; contrôle du code vert ; bilan mensuel inchangé.
11. **Livrable :** `ledger.gd`, modifications, rapport.
12. **Passage :** validation.

### I-01-07 — Générateurs aléatoires par système
1. **Identifiant :** I-01-07. P0.
2. **Objectif :** un générateur par système de simulation, semé depuis la graine de la partie (P7-D3).
3. **Fichiers concernés :** `bench/registry.gd`, `bench/city_life.gd`, `bench/missions.gd`, `bench/citizens.gd`, `bench/economy.gd`, `bench/dispatch.gd`, `bench/weather.gd`.
4. **Fonctions concernées :** tirages de `city_life` sur `_rng` partagé (`bench_scene.gd:234` ; par exemple `city_life.gd:247, 269, 514-530`) ; `randi()` global (`missions.gd:431-434, 560, 740, 832`) ; graines fixes (`citizens.gd:123`, `economy.gd:54`, `dispatch.gd:51`).
5. **Modifications prévues :** `registry.rng(nom)`, qui renvoie le générateur du système. Les générateurs de rendu (`city_build.gd:865-935`) et de terrain restent à part.
6. **Préconditions :** I-01-02.
7. **Dépendances :** —
8. **Risques :** faible ; les tirages changent, donc certains tests à graine fixe voient d'autres valeurs. Parade : les critères des tests portent sur des fourchettes.
9. **Tests :** T-INT-09 ; contrôle du code « aucun `randi()` ou `randf()` global dans la simulation ».
10. **Critères d'acceptation :** deux parties de même graine et mêmes actions identiques sur 30 jours.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

### I-01-08 — Sauvegarde v11 : format, écriture atomique, migrations
1. **Identifiant :** I-01-08. P0.
2. **Objectif :** mettre en place `07_01` : format 11 avec `meta`, écriture atomique, chaîne de migrations, réparation des références, rapport de chargement, conservation des fichiers v10 (P7-D1, P7-D4).
3. **Fichiers concernés :** `bench/game_scene.gd`, `bench/save_migrations.gd` (nouveau), `bench/game_ui.gd` (écran des emplacements), `bench/citizens.gd`, `bench/dispatch.gd`.
4. **Fonctions concernées :** `_save` (`game_scene.gd:758`, écriture l. 791-795) ; `_load` (`game_scene.gd:832`) ; `_save_problem` (`game_scene.gd:803`) ; `_slot_meta` (`game_scene.gd:744`) ; `citizens.load_data` (`citizens.gd:1105`, repli « tout ou rien » l. 1116-1129).
5. **Modifications prévues :**
   - `_migrate_vN_to_vN1` pour les versions 1 à 10, en reprenant les valeurs par défaut actuelles (`07_01` §7.2) ;
   - migration 10 → 11 avec les étapes 1, 2, 13 et 14 de `07_01` §7.3 (identifiants, temps, générateurs, contrôles) ;
   - grand livre ouvert avec le solde ;
   - les autres étapes de la migration sont ajoutées par les lots suivants, chacune avec sa version [DÉC P9-D1].
6. **Préconditions :** I-01-03 à I-01-07.
7. **Dépendances :** —
8. **Risques :** élevé ; perte de partie. Parade : fichier v10 jamais réécrit, `ville_N.v10.json` créé à la première sauvegarde v11.
9. **Tests :** T-SAV-01 à 07, T-SAV-12 à 14, `test_compat`, `test_etat`, `test_menages`.
10. **Critères d'acceptation :** les 3 sauvegardes de test et l'emplacement 3 se chargent ; arrêt simulé à chaque étape de l'écriture sans perte ; 10 références cassées donnent 10 réparations, population conservée.
11. **Livrable :** `save_migrations.gd`, modifications, rapport.
12. **Passage :** validation ; à partir de là, **chaque lot ajoute sa migration et ses tests de sauvegarde**.

### I-01-09 — État des bâtiments : `hp` et `occ`, retrait de `bad`
1. **Identifiant :** I-01-09. P0.
2. **Objectif :** décision D2. `hp` est la seule source de l'état physique, `occ` (occupé, vacant, abandonné, condamné) le statut d'occupation, et `bad` disparaît (`05_03` §C.2).
3. **Fichiers concernés :** `bench/city_life.gd`, `bench/dispatch.gd`, `bench/economy.gd`, `bench/citizens.gd`, `bench/city_build.gd`, `bench/fleet.gd`, `bench/game_ui.gd`, `bench/gestion.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :**
   - `_degrade` (`city_life.gd:176`), retirée en fin d'intervention ;
   - `_month_update` (`city_life.gd:285-289`, remise à zéro par la satisfaction, retirée) ;
   - `_daily_wear` (`city_life.gd:714`) ; `_hurt` (`city_life.gd:699`) ;
   - `dispatch.gd:404` (incrément de `bad`), remplacé par `city_life.damage` (nouveau) ;
   - `economy.gd:240` (appel de `_degrade`), retiré ;
   - les lectures de `bad ≥ 3`, à remplacer par `occ` : environ 30 occurrences, par exemple `citizens.gd:259, 285, 534`, `city_life.gd:23, 116, 600, 633`, `fleet.gd:345`, `game_ui.gd:1246, 1270`, `gestion.gd:1456, 1478`.
5. **Modifications prévues :**
   - `set_occupancy(id, occ, cause)` (nouveau) ;
   - abandon si vacant depuis plus de 6 jours et `hp < 30` ; démolition 6 jours après une condamnation [PI] ;
   - migration `bad` → `occ` (`07_01` §7.3, étape 3).
6. **Préconditions :** I-01-05, I-01-08.
7. **Dépendances :** —
8. **Risques :** élevé ; beaucoup de lecteurs. Parade : accesseur `is_abandoned(b)` introduit d'abord, lecteurs migrés, puis `bad` retiré.
9. **Tests :** T-LOG-07, T-LOG-13, T-LOG-14 ; `test_phase2`, `test_etat` (mis à jour, avec justification).
10. **Critères d'acceptation :** aucune écriture de `bad` (contrôle du code) ; même nombre de bâtiments abandonnés au premier jour après migration ; tests verts.
11. **Livrable :** modifications, migration, rapport.
12. **Passage :** validation.

### I-01-10 — Instantané du trafic (A9)
1. **Identifiant :** I-01-10. P1.
2. **Objectif :** le trafic, qui tourne dans un fil séparé, publie une copie lue par les autres systèmes. Cela corrige la lecture non synchronisée (A9).
3. **Fichiers concernés :** `bench/city_sim.gd`, `bench/dispatch.gd`.
4. **Fonctions concernées :** `_tick_task` (`city_sim.gd:314`) ; `_new_accident` (`dispatch.gd:215`).
5. **Modifications prévues :** copie publiée à la fin de la tâche (vitesses, véhicules à l'arrêt, puis véhicules-kilomètres par quartier en L6). `_new_accident` lit cette copie.
6. **Préconditions :** I-01-02.
7. **Dépendances :** —
8. **Risques :** moyen ; coût de la copie. Parade : copie des seuls tableaux nécessaires.
9. **Tests :** T-MOB-12 ; `test_phase3`, `test_phase3b`, `test_phase45`.
10. **Critères d'acceptation :** plus aucune lecture de `sim._v_on` ou `sim._v_seg` hors du fil ; 1 000 accidents générés sans erreur.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

### I-01-11 — Sauvegarde automatique et fenêtre réduite
1. **Identifiant :** I-01-11. P1.
2. **Objectif :** P7-D2 et P7-D6.
3. **Fichiers concernés :** `bench/game_scene.gd`, `bench/game_ui.gd`, `bench/sim_clock.gd`.
4. **Fonctions concernées :** `_save` (`game_scene.gd:758`) ; `_load_settings` (`game_ui.gd:822`) ; réglage de la limite d'images (`game_ui.gd:879`) ; `_notification` (nouveau, réduction et fermeture).
5. **Modifications prévues :**
   - emplacement « Auto » en rotation (`auto_a`, `auto_b`), écrit à chaque fin de mois et à la fermeture, désactivable ;
   - fenêtre réduite : 20 images par seconde [PI], rendu, piétons et vignettes coupés ; simulation à la même vitesse.
6. **Préconditions :** I-01-08.
7. **Dépendances :** —
8. **Risques :** comportement de Godot 4.7 sous Windows à vérifier ; parade : mesure sur le PC du propriétaire.
9. **Tests :** T-SAV-15, T-PERF-07.
10. **Critères d'acceptation :** emplacements du joueur jamais écrasés ; charge du processeur au moins 50 % plus basse fenêtre réduite [PI] ; congestion du jour à ± 10 %.
11. **Livrable :** modifications et rapport. Fin du lot L1.
12. **Passage :** validation du lot L1 entier (rapport de lot : 12 tests existants, invariants, sauvegardes).

---

## 5. Lot L2 — Démographie (P1)

Référence de conception : `05_01_DEMOGRAPHIE.md` (sections C, G, L, N). Nouveau fichier : `bench/demography.gd`.

### I-02-01 — Personnes datées
1. **Identifiant :** I-02-01. P1.
2. **Objectif :** chaque personne a `birth`, `sex`, `status`, `hurt_until`, `unemp_since`, `leave_fail`. `_age` en 3 tranches devient une donnée dérivée.
3. **Fichiers concernés :** `bench/citizens.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :** `_add_agent` (`citizens.gd:365`) ; `_add_household` (`citizens.gd:230`) ; `save_data` / `load_data` (`citizens.gd:1079, 1105`).
5. **Modifications prévues :** tableaux compactés ; `age(i)` calculé depuis `birth` et `DEMO_YEAR_DAYS` = 3 ; migration étape 4.
6. **Préconditions :** lot L1 validé.
7. **Dépendances :** I-01-03, I-01-04.
8. **Risques :** moyen ; lecteurs de `_age`. Parade : `_age` maintenu comme cache dérivé pendant la transition.
9. **Tests :** T-DEM-03, T-DEM-06, T-DEM-12.
10. **Critères d'acceptation :** tranches dérivées identiques à l'ancien `_age` après migration ; sauvegarde et rechargement exacts.
11. **Livrable :** modifications, migration, rapport.
12. **Passage :** validation.

### I-02-02 — Ménages pondérés et population unique
1. **Identifiant :** I-02-02. P1.
2. **Objectif :** décision D3. La population est la somme des ménages pondérés. Les groupes anonymes et les écritures de `_residents` disparaissent.
3. **Fichiers concernés :** `bench/citizens.gd`, `bench/households.gd`, `bench/city_life.gd`, `bench/city_build.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :**
   - `_process_inner` (`citizens.gd:552`, pilotage par `_residents` l. 557-573, groupes l. 575-580) ; `_recompute_groups` (`citizens.gd:527`, retirée) ; `consider_move` (`citizens.gd:347`, l. 359) ;
   - `_advance_city` (`city_life.gd:319`, l. 343-345) ; `_compute_stats` (`city_life.gd:8`, l. 58-62) ;
   - `_evict` (`city_build.gd:810`, l. 814-815) ;
   - `households.add` / `remove` / `compute` (`households.gd:86, 143, 183`).
5. **Modifications prévues :** colonne `weight` ; ménages pondérés au-delà de 10 000 agents ; `_pop` = Σ taille × poids ; migration étape 5.
6. **Préconditions :** I-02-01.
7. **Dépendances :** —
8. **Risques :** élevé ; la population affichée pilote beaucoup d'effets. Parade : comparaison avec la révision 17 à ± 1 %.
9. **Tests :** T-DEM-07, T-DEM-10, INV-01 (activé) ; `test_menages` (mis à jour).
10. **Critères d'acceptation :** INV-01 vrai chaque jour ; aucune écriture de `_residents` (contrôle du code) ; population migrée = `residents` à ± 1 ménage.
11. **Livrable :** modifications, migration, rapport.
12. **Passage :** validation.

### I-02-03 — Naissances, vieillissement, décès
1. **Identifiant :** I-02-03. P1.
2. **Objectif :** cycle de vie de `05_01` §C.3 à C.5 : table de mortalité, fécondité selon les couples, décès liés aux incidents avec leurs plafonds et leur réglage.
3. **Fichiers concernés :** `bench/demography.gd` (nouveau), `bench/citizens.gd`, `bench/sim_clock.gd`.
4. **Fonctions concernées :** `demography.on_day()`, `on_month()` (nouveau, priorité 40) ; création et retrait par `households.add`, `_add_agent`, `_remove_agent`.
5. **Modifications prévues :** paramètres de `05_01` (marqués [PI]) ; événements `naissance` et `deces`.
6. **Préconditions :** I-02-02.
7. **Dépendances :** —
8. **Risques :** dérive de la population ; parade : T-SIM-02.
9. **Tests :** T-DEM-01, 02, 04, 08, 09, 15 à 18 ; T-OBL-01.
10. **Critères d'acceptation :** espérance de vie dans [80 ; 86] ; taux dans les fourchettes de `05_01` ; plafonds respectés.
11. **Livrable :** `demography.gd`, modifications, rapport.
12. **Passage :** validation.

### I-02-04 — Formation et séparation des ménages
1. **Identifiant :** I-02-04. P1.
2. **Objectif :** mise en couple, départ du foyer, séparation et recomposition (`05_01` §C.6).
3. **Fichiers concernés :** `bench/demography.gd`, `bench/citizens.gd`.
4. **Fonctions concernées :** `demography.on_day` ; `_find_home` (`citizens.gd:269`) pour les recherches de logement ; `_move_household` (`citizens.gd:301`).
5. **Modifications prévues :** transitions avec leurs probabilités [PI] ; logement plein → recherche, ou échec compté (`leave_fail`).
6. **Préconditions :** I-02-03.
7. **Dépendances :** —
8. **Risques :** surpeuplement ; parade : T-DEM-11.
9. **Tests :** T-DEM-11, T-DEM-17 ; T-OBL-02.
10. **Critères d'acceptation :** aucun logement au-delà de sa capacité ; événements de formation et de séparation présents ; INV-02 vrai.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

### I-02-05 — Arrivées et départs par ménage
1. **Identifiant :** I-02-05. P1.
2. **Objectif :** les arrivées et les départs deviennent des décisions de ménages, avec une cause (`05_01` §C.7, P6-D1). Les flux agrégés `inflow` et `outflow` disparaissent.
3. **Fichiers concernés :** `bench/citizens.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `_advance_city` (`city_life.gd:319`, attractivité l. 340 conservée) ; `consider_move` (`citizens.gd:347`) ; `_add_household` (`citizens.gd:230`).
5. **Modifications prévues :**
   - demande d'arrivée selon l'attractivité et les logements libres ;
   - départs pour chômage selon les années de vie, droits selon les mois, plafond de 2 % des ménages par année de vie.
6. **Préconditions :** I-02-02.
7. **Dépendances :** —
8. **Risques :** élevé ; croissance des villes modifiée. Parade : comparaison de la croissance sur 60 jours avec la révision 17, à ± 15 % [PI].
9. **Tests :** T-DEM-05, T-INT-08 ; T-OBL-03 ; `test_run`, `test_phase2`.
10. **Critères d'acceptation :** chaque départ a une cause ; plafond respecté ; INV-01 vrai. Fin du lot L2.
11. **Livrable :** modifications et rapport de lot.
12. **Passage :** validation du lot L2.

---

## 6. Lots L3 à L8 — Dimensions

Chaque fiche renvoie à la section du document de conception validé, qui donne les règles, les données, les fonctions (section G), la migration (section L) et les tests (section N). **Le développeur lit la section indiquée avant de commencer.**

### Lot L3 — Économie et emploi (`05_02_ECONOMIE_EMPLOI.md`)

#### I-03-01 — Entreprises et postes par niveau
1. **Identifiant :** I-03-01. P1.
2. **Objectif :** l'entreprise devient une entité (`fid`) rattachée à un local, avec des postes par niveau, une qualification et un salaire (`05_02` §C.1-C.3).
3. **Fichiers concernés :** `bench/economy.gd`, `bench/citizens.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :** `ensure` (`economy.gd:109`) ; `capacity`, `activity` (`economy.gd:68, 78`) ; `load_building` (`economy.gd:244`) ; `workers_at` (`citizens.gd:1072`).
5. **Modifications prévues :** tableau `firms` ; `b.firm` ; `skill` par personne ; migration étape 6.
6. **Préconditions :** lot L2 validé.
7. **Dépendances :** I-01-04, I-02-01.
8. **Risques :** élevé (emplois lus partout). Parade : `workers_at` garde sa signature.
9. **Tests :** T-ECO-06 à 08, T-ECO-10, T-ECO-13, T-ECO-14.
10. **Critères d'acceptation :** une entreprise par local qui avait `et` ; INV-03 activé et vrai.
11. **Livrable :** modifications, migration, rapport.
12. **Passage :** validation.

#### I-03-02 — Recrutement et licenciement par l'entreprise
1. **Identifiant :** I-03-02. P1.
2. **Objectif :** remplacer la cible globale `jobs_target` par des décisions d'entreprise (`05_02` §C.4-C.5).
3. **Fichiers concernés :** `bench/economy.gd`, `bench/citizens.gd`.
4. **Fonctions concernées :** `on_day` (`economy.gd:160`) ; `_process_inner`, section emploi (`citizens.gd:582-620`) ; `_assign`, `_unassign` (`citizens.gd:816, 844`) ; `_check_work` (`citizens.gd:1033`).
5. **Modifications prévues :** recrutement par distance et qualification ; licenciement des moins anciens ; événements `embauche` et `licenciement`.
6. **Préconditions :** I-03-01.
7. **Dépendances :** I-01-05.
8. **Risques :** élevé ; chômage d'équilibre modifié. Parade : T-ECO-11.
9. **Tests :** T-OBL-04, T-OBL-05, T-ECO-02, T-ECO-05, T-ECO-11 ; `test_phase3`.
10. **Critères d'acceptation :** chômage de la ville de référence dans [3 ; 20] % sur 120 jours ; aucun double licenciement.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-03-03 — Fermeture différée et reprise des locaux
1. **Identifiant :** I-03-03. P1.
2. **Objectif :** fermeture réelle, local vacant, reprise au plus tôt 2 jours après, selon la demande (`05_02` §C.6-C.7, A5, ECO-04).
3. **Fichiers concernés :** `bench/economy.gd`.
4. **Fonctions concernées :** `bankrupt` (`economy.gd:228`), qui devient `close_firm(fid)` ; `ensure` (`economy.gd:109`).
5. **Modifications prévues :** plus de repreneur immédiat ; événement `entreprise_fermee` ; les 17 étapes de la phase 6 (§5) deviennent observables.
6. **Préconditions :** I-03-02, I-01-09.
7. **Dépendances :** —
8. **Risques :** moyen ; `test_phase2` vérifie l'ancien comportement. Parade : mise à jour justifiée.
9. **Tests :** T-OBL-06, T-INT-01, T-ECO-01, T-ECO-09, T-ECO-16.
10. **Critères d'acceptation :** les 17 étapes, dans l'ordre et aux délais prévus ; aucune reprise avant 2 jours.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-03-04 — Budget des ménages, consommation, stocks
1. **Identifiant :** I-03-04. P2.
2. **Objectif :** budget complet des ménages (épargne, dettes, impayés), consommation captée par les commerces, stocks et prix (`05_02` §C.5, C.8).
3. **Fichiers concernés :** `bench/households.gd`, `bench/economy.gd`.
4. **Fonctions concernées :** `households.compute` (`households.gd:183`) ; `effort` (`households.gd:178`) ; `accounts` (`economy.gd:131`).
5. **Modifications prévues :** `savings`, `debt`, `arrears_m` ; dépense par poste ; recettes des commerces selon la clientèle réelle.
6. **Préconditions :** I-03-02.
7. **Dépendances :** —
8. **Risques :** équilibre des commerces ; parade : T-ECO-03 et T-ECO-11.
9. **Tests :** T-ECO-03, T-ECO-04.
10. **Critères d'acceptation :** recettes des commerces voisins en baisse après une fermeture, à ± 5 % du montant attendu ; aucune valeur négative interdite (INV-09).
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-03-05 — Fiscalité des entreprises sur le chiffre d'affaires
1. **Identifiant :** I-03-05. P2.
2. **Objectif :** impôt des entreprises assis sur le chiffre d'affaires, encaissé par le grand livre (`05_02` §C.9).
3. **Fichiers concernés :** `bench/city_life.gd`.
4. **Fonctions concernées :** `_business_tax` (`city_life.gd:166`) ; `_monthly_flows` (`city_life.gd:103`).
5. **Modifications prévues :** nouvelle assiette ; écriture par catégorie dans le grand livre.
6. **Préconditions :** I-03-04, I-01-06.
7. **Dépendances :** —
8. **Risques :** recettes municipales modifiées ; parade : T-ECO-12.
9. **Tests :** T-ECO-12.
10. **Critères d'acceptation :** recette mensuelle des entreprises égale à l'ancienne formule à ± 30 % au basculement. Fin du lot L3.
11. **Livrable :** modifications et rapport de lot.
12. **Passage :** validation du lot L3.

### Lot L4 — Logement (`05_03_LOGEMENT.md`)

#### I-04-01 — Logements typés et baux
1. **Identifiant :** I-04-01. P1.
2. **Objectif :** groupes de logements par type dans chaque immeuble ; bail (loyer fixé, révision mensuelle d'au plus 3 %) (`05_03` §C.1, C.3).
3. **Fichiers concernés :** `bench/citizens.gd`, `bench/households.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :** `_capacity` (`citizens.gd:225`) ; `_scan_homes` (`citizens.gd:253`) ; `_move_household` (`citizens.gd:301`) ; `rent_for` (`households.gd:159`) ; `compute` (`households.gd:183`).
5. **Modifications prévues :** `unit_type`, `lease_rent`, `lease_day` ; migration étape 7.
6. **Préconditions :** lot L3 validé.
7. **Dépendances :** I-03-04.
8. **Risques :** élevé (capacité). Parade : T-LOG-11.
9. **Tests :** T-LOG-05, 06, 11, 12, 13.
10. **Critères d'acceptation :** capacité en personnes à ± 10 % ; INV-02 vrai ; débordements signalés dans le rapport de migration.
11. **Livrable :** modifications, migration, rapport.
12. **Passage :** validation.

#### I-04-02 — Parcours de précarité et foyers
1. **Identifiant :** I-04-02. P1.
2. **Objectif :** états Normal, Difficulté, Impayé, Procédure, Expulsé, Hébergé, Rue (`05_03` §C.8). Les sans-abri sont des ménages, et non plus un nombre calculé.
3. **Fichiers concernés :** `bench/citizens.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `evict` (`citizens.gd:189`) ; `_monthly_precarity`, `_update_street` (`city_life.gd:537, 552`).
5. **Modifications prévues :** délais de 2 mois, 3 mois, puis 1 mois ; foyers attribués aux ménages ; `_homeless` dérivé.
6. **Préconditions :** I-04-01.
7. **Dépendances :** I-03-04 (impayés).
8. **Risques :** moyen ; parade : T-LOG-08.
9. **Tests :** T-LOG-01, 02, 08 ; `test_run`.
10. **Critères d'acceptation :** parcours complet observé avec ses délais ; aucun ménage sans état.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-04-03 — Choix du logement et valeur foncière
1. **Identifiant :** I-04-03. P2.
2. **Objectif :** score multicritère (prix, taille, distance au travail, qualité, services, sécurité) ; valeur foncière avec un terme de tension (`05_03` §C.6, C.9).
3. **Fichiers concernés :** `bench/citizens.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `_find_home` (`citizens.gd:269`) ; `consider_move`, `_daily_moves` (`citizens.gd:347, 325`) ; `_fx_land` (`city_life.gd:1214`).
5. **Modifications prévues :** score et logit ; plafond de ressources du logement social (`social_ok`, `households.gd:174`).
6. **Préconditions :** I-04-01.
7. **Dépendances :** I-05-01 souhaitable (services) ; en attendant, la couverture actuelle est utilisée.
8. **Risques :** ségrégation excessive ; parade : T-LOG-09, T-LOG-10.
9. **Tests :** T-LOG-03, 04, 09, 10.
10. **Critères d'acceptation :** critères des tests ; aucune hausse de valeur foncière sans demande.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-04-04 — Usure, abandon, condamnation, démolition
1. **Identifiant :** I-04-04. P1.
2. **Objectif :** causes d'usure identifiées (âge, vacance, entretien) et démolition d'un immeuble occupé sans ménage oublié (`05_03` §C.2, C.4).
3. **Fichiers concernés :** `bench/city_life.gd`, `bench/citizens.gd`.
4. **Fonctions concernées :** `_daily_wear` (`city_life.gd:714`) ; `set_occupancy` (I-01-09) ; `_remove_building` (`city_build.gd:796`) ; `_evict` (`city_build.gd:810`).
5. **Modifications prévues :** évacuation par `citizens` à la réception d'un événement ; démolition au plus tôt 6 jours après la condamnation.
   - **Note du 12 déc. 2026 (décision D-3 A, I-01-09).** Depuis I-01-09, plus aucun déclin par moral bas ni par faillite, et aucun relais provisoire. Avec les valeurs prévues au §C.4 (`WEAR_VACANT` 0,15 et `WEAR_AGE` 0,02 point par jour), un bâtiment vide met environ 400 jours de jeu à passer sous 30 points. L'abandon reste donc très rare : valeurs à recaler ici, avec mesure sur une partie longue.
   - Déjà fait en I-01-09 : `set_occupancy`, statuts et dates, condamnation sous 10 points, démolition 6 jours après, `city_life.damage`.
6. **Préconditions :** I-04-02.
7. **Dépendances :** I-01-09.
8. **Risques :** moyen ; parade : T-OBL-07.
9. **Tests :** T-OBL-07, T-LOG-03, T-LOG-07.
10. **Critères d'acceptation :** tous les ménages évacués ont un état ; INV-06 vrai. Fin du lot L4.
11. **Livrable :** modifications et rapport de lot.
12. **Passage :** validation du lot L4.

### Lot L5 — Services publics (`05_04_SERVICES_PUBLICS.md`)

#### I-05-01 — Carte d'accès par le réseau
1. **Identifiant :** I-05-01. P1.
2. **Objectif :** couverture des services calculée par distance sur le réseau routier (P5.4-D4).
3. **Fichiers concernés :** `bench/routes.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `multi_source_dist` (nouveau, dans `routes.gd`) ; `_fx_coverage` (`city_life.gd:927`).
5. **Modifications prévues :** services 12 à 15 et 21 lus depuis la carte d'accès ; parcs inchangés.
6. **Préconditions :** lot L4 validé.
7. **Dépendances :** —
8. **Risques :** couverture plus faible dans les villes mal reliées ; parade : message au premier chargement.
9. **Tests :** T-SER-06, T-SER-07.
10. **Critères d'acceptation :** rivière sans pont → couverture 0 ; recalcul en moins de 2 ms.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-05-02 — Institutions, effectifs, files d'attente
1. **Identifiant :** I-05-02. P1.
2. **Objectif :** institutions avec des postes publics réels (employeur « Ville »), une qualité, des files et des listes d'attente scolaires (`05_04` §C.1-C.3, P5.4-D3).
3. **Fichiers concernés :** `bench/institutions.gd` (nouveau), `bench/city_life.gd`, `bench/citizens.gd`, `bench/game_ui.gd`, `bench/gestion.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :** `_fx_stamp_buildings` (`city_life.gd:965`, saturation l. 977-983) ; `_assign` (`citizens.gd:816`) ; `_monthly_flows` (`city_life.gd:103`, entretien l. 114) ; fiche de bâtiment (`game_ui.gd:1137`) ; Gestion (`gestion.gd:861, 1058`).
5. **Modifications prévues :** migration à effectif complet (étape 8) ; salaires publics au grand livre.
6. **Préconditions :** I-05-01, I-03-02.
7. **Dépendances :** —
8. **Risques :** élevé ; chute de capacité. Parade : effectif complet à la migration.
9. **Tests :** T-OBL-08, T-SER-01 à 03, T-SER-09, T-SER-12, T-SER-16, T-SER-17.
10. **Critères d'acceptation :** capacités au premier jour à ± 1 % ; liste d'attente servie dans l'ordre.
11. **Livrable :** `institutions.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-05-03 — Santé individuelle et malaises
1. **Identifiant :** I-05-03. P2.
2. **Objectif :** santé abstraite par personne, consultations, malaises issus de l'attente, hospitalisations (`05_04` §C.4).
3. **Fichiers concernés :** `bench/institutions.gd`, `bench/dispatch.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** formule `sick` (`city_life.gd:1291`) ; `_generate` (`dispatch.gd:175`) ; `_med_result`, `_grave` (`dispatch.gd:411, 424`).
5. **Modifications prévues :** `sante` par personne ; incident `T_MED` issu d'une file ; décès selon 5.1.
6. **Préconditions :** I-05-02, I-02-03.
7. **Dépendances :** —
8. **Risques :** mortalité excessive ; parade : plafonds de 5.1, T-SIM-04.
9. **Tests :** T-OBL-09, T-SER-10, T-SER-11.
10. **Critères d'acceptation :** chaîne attente → malaise → ambulance → hospitalisation tracée par `cause` ; plafonds respectés.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-05-04 — Programmes d'aide
1. **Identifiant :** I-05-04. P1.
2. **Objectif :** aides nationales hors caisse municipale ; programmes municipaux au grand livre avec `ECHELLE_SOCIALE` (P5.4-D1, D2).
3. **Fichiers concernés :** `bench/aid_programs.gd` (nouveau), `bench/households.gd`.
4. **Fonctions concernées :** `households.compute` (`households.gd:183`, aides l. 193-206) ; `_monthly_flows` (`city_life.gd:103`, social l. 139-140).
5. **Modifications prévues :** éligibilité, droits ouverts, plafond budgétaire municipal.
6. **Préconditions :** I-05-02, I-03-04.
7. **Dépendances :** I-01-06.
8. **Risques :** solde municipal modifié ; parade : T-SER-05.
9. **Tests :** T-SER-04, 05, 15.
10. **Critères d'acceptation :** débits sociaux municipaux = versements municipaux ; dépense ≤ plafond.
11. **Livrable :** `aid_programs.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-05-05 — Pannes de réseau et secours plafonnés
1. **Identifiant :** I-05-05. P2.
2. **Objectif :** pannes (réglage « Réduits » par défaut) et unités de secours plafonnées par les effectifs (P5.4-D5).
3. **Fichiers concernés :** `bench/city_life.gd`, `bench/dispatch.gd`, `bench/institutions.gd`.
4. **Fonctions concernées :** `_fx_networks` (`city_life.gd:1013`) ; `_station`, `units_of` (`dispatch.gd:300, 277`) ; `_send_pending` (`dispatch.gd:317`).
5. **Modifications prévues :** probabilité de panne selon `hp` ; priorité de desserte ; unités = effectif × taux.
6. **Préconditions :** I-05-02.
7. **Dépendances :** —
8. **Risques :** frustration du joueur ; parade : réglage, « Réduits » par défaut.
9. **Tests :** T-SER-12, T-SER-14 ; `test_phase45`.
10. **Critères d'acceptation :** critères des tests. Fin du lot L5.
11. **Livrable :** modifications et rapport de lot.
12. **Passage :** validation du lot L5.

### Lot L6 — Mobilité (`05_05_MOBILITE.md`)

#### I-06-01 — Voitures des ménages et choix de mode
1. **Identifiant :** I-06-01. P1.
2. **Objectif :** 0 à 2 voitures par ménage ; choix de mode par coût généralisé et logit, avec un mode habituel (P5.5-D1, D2).
3. **Fichiers concernés :** `bench/mobility.gd` (nouveau), `bench/citizens.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :** `_pick_mode` (`citizens.gd:412`) ; `_minutes`, `_minutes_to` (`citizens.gd:786, 796`) ; `_refresh_cmin` (`citizens.gd:1008`).
5. **Modifications prévues :** `cars`, `mode`, `pmr` ; migration étape 9 (partie voitures et modes).
6. **Préconditions :** lot L5 validé.
7. **Dépendances :** I-03-04 (revenus).
8. **Risques :** élevé ; trafic visible modifié. Parade : part modale du premier jour à ± 10 points (T-MOB-14).
9. **Tests :** T-MOB-05 à 07, T-MOB-13, T-MOB-14 ; `test_phase3b` (mis à jour).
10. **Critères d'acceptation :** aucun mode indisponible choisi ; ≤ 0,05 ms par choix.
11. **Livrable :** `mobility.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-06-02 — Lignes : tarif, bus par ligne, correspondance
1. **Identifiant :** I-06-02. P2.
2. **Objectif :** tarif et nombre de bus réglés par le joueur pour chaque ligne ; une correspondance possible (P5.5-D3).
3. **Fichiers concernés :** `bench/fleet.gd`, `bench/mobility.gd`, `bench/game_ui.gd`.
4. **Fonctions concernées :** `rebuild` (`fleet.gd:166`, nombre de bus l. 225) ; `link`, `add_passenger` (`fleet.gd:509, 558`) ; `_expire_waiting`, `on_day` (`fleet.gd:599, 644`) ; `save_data` / `load_data` (`fleet.gd:765, 772`).
5. **Modifications prévues :** `buses`, `fare` ; recettes au grand livre ; message de première migration (tarif de 1,50 € ou gratuité).
6. **Préconditions :** I-06-01.
7. **Dépendances :** I-01-06.
8. **Risques :** moyen.
9. **Tests :** T-OBL-10, T-MOB-02, 03, 08, 09.
10. **Critères d'acceptation :** critères des tests.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-06-03 — Congestion par quartier et nouveaux motifs
1. **Identifiant :** I-06-03. P2.
2. **Objectif :** congestion par quartier tirée de l'instantané ; motifs santé et démarches (P5.5-D4).
3. **Fichiers concernés :** `bench/city_sim.gd`, `bench/mobility.gd`, `bench/citizens.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `_tick_task` (`city_sim.gd:314`) ; énumération des motifs (`citizens.gd:36`) ; `_step_agent` (`citizens.gd:655`) ; cible de véhicules (`city_life.gd:875`) ; bruit routier (`city_life.gd:952, 954`).
5. **Modifications prévues :** véhicules-kilomètres et vitesses par quartier ; `P_HEALTH`, `P_ADMIN` ; tableaux de trajets complétés.
6. **Préconditions :** I-06-01, I-01-10.
7. **Dépendances :** —
8. **Risques :** moyen.
9. **Tests :** T-MOB-01, T-MOB-04, T-MOB-11.
10. **Critères d'acceptation :** critères des tests.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-06-04 — Logistique reliée aux stocks
1. **Identifiant :** I-06-04. P2.
2. **Objectif :** chaque camion de livraison correspond à une commande réelle d'une entreprise (P5.5-D5).
3. **Fichiers concernés :** `bench/logistics.gd` (nouveau), `bench/fleet.gd`, `bench/economy.gd`.
4. **Fonctions concernées :** `_spawn_truck` (`fleet.gd:341`) ; stocks de I-03-04.
5. **Modifications prévues :** commandes, retards, événement `DeliveryFailed`.
6. **Préconditions :** I-06-01, I-03-04.
7. **Dépendances :** —
8. **Risques :** moyen.
9. **Tests :** T-MOB-10.
10. **Critères d'acceptation :** route coupée → `DeliveryFailed` puis rupture de stock. Fin du lot L6.
11. **Livrable :** `logistics.gd`, modifications, rapport de lot.
12. **Passage :** validation du lot L6.

### Lot L7 — Vie sociale et environnement (`05_06_VIE_SOCIALE.md`, `05_07_ENVIRONNEMENT.md`)

#### I-07-01 — Satisfaction en sept dimensions
1. **Identifiant :** I-07-01. P1.
2. **Objectif :** sept dimensions de satisfaction, globale recalée à ± 3 points de la révision 17 (P5.6-D2).
3. **Fichiers concernés :** `bench/satisfaction.gd` (nouveau, ou section de `social.gd`), `bench/city_life.gd`, `bench/gestion.gd`, `bench/game_ui.gd`, `bench/game_scene.gd`.
4. **Fonctions concernées :** `_fx_sat` (`city_life.gd:1273`, formule l. 1300-1304, pénalités l. 1313-1323) ; `_cov_bonus`, `_cov_sat` (`city_life.gd:1335, 1330`) ; HUD (`game_scene.gd:1336`) ; Gestion (`gestion.gd:828, 1063`) ; tableau de bord (`game_ui.gd:747`).
5. **Modifications prévues :** dimensions et poids ; « Moral » garde la valeur globale ; détail par dimension dans l'interface.
6. **Préconditions :** lot L6 validé.
7. **Dépendances :** —
8. **Risques :** élevé ; le moral pilote les départs. Parade : recalage (T-SOC-05).
9. **Tests :** T-SOC-04, T-SOC-05, T-SOC-13.
10. **Critères d'acceptation :** moral moyen à ± 3 points de la révision 17 ; comportement A + B conservé.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-07-02 — Liens, préférences, plaintes, tensions
1. **Identifiant :** I-07-02. P2.
2. **Objectif :** liens sociaux (6 au plus hors famille), préférences, plaintes par quartier menant à des tensions ; `social.gd` devient le seul écrivain de `_mood` (P5.6-D1, D3).
3. **Fichiers concernés :** `bench/social.gd` (nouveau), `bench/citizens.gd`, `bench/missions.gd`.
4. **Fonctions concernées :** sorties (`citizens.gd:673-683`) ; `_pick_fun` (`citizens.gd:860`) ; écritures de `_mood` (`missions.gd:656, 662, 775`), qui passent par `social.add_mood`.
5. **Modifications prévues :** amorçage des liens pendant 3 jours après migration (étape 10).
6. **Préconditions :** I-07-01.
7. **Dépendances :** —
8. **Risques :** coût ; parade : T-SOC-12 (≤ 4 ms).
9. **Tests :** T-SOC-02, 03, 06 à 11.
10. **Critères d'acceptation :** INV-11 activé et vrai ; aucune écriture de `_mood` hors `social.gd` et du chargement.
11. **Livrable :** `social.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-07-03 — Bibliothèque, salle des fêtes, maison des associations
1. **Identifiant :** I-07-03. P3.
2. **Objectif :** trois équipements nouveaux (SVC 28 à 30) (P5.6-D4).
3. **Fichiers concernés :** `bench/city_data.gd`, `bench/building_kit.gd`, `bench/social.gd`, `bench/game_ui.gd`.
4. **Fonctions concernées :** catalogue `SVC` (`city_data.gd:438`).
5. **Modifications prévues :** entrées du catalogue, modèles 3D simples, effets sur la participation.
6. **Préconditions :** I-07-02.
7. **Dépendances :** —
8. **Risques :** faible.
9. **Tests :** T-SOC-01, T-SOC-10 ; `test_ui` (boutons).
10. **Critères d'acceptation :** critères des tests ; boutons actifs.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-07-04 — Climat simulé (A7)
1. **Identifiant :** I-07-04. P1.
2. **Objectif :** `climate.gd` décide la météo (saisons par mois calendaire, température, pluie, vent) ; `weather.gd` l'affiche (P5.7-D2).
3. **Fichiers concernés :** `bench/climate.gd` (nouveau), `bench/weather.gd`.
4. **Fonctions concernées :** `weather._process_inner` (`weather.gd:71`, tirage aléatoire l. 76-79).
5. **Modifications prévues :** état climatique quotidien, priorité 15 ; l'affichage suit cet état.
6. **Préconditions :** I-01-03, I-01-07. Cette intervention peut être avancée dès la fin de L1 si le propriétaire le souhaite.
7. **Dépendances :** —
8. **Risques :** faible.
9. **Tests :** T-ENV-07.
10. **Critères d'acceptation :** même graine, même suite météo ; affichage conforme à l'état.
11. **Livrable :** `climate.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-07-05 — Air persistant, bruit, sols, eau
1. **Identifiant :** I-07-05. P2.
2. **Objectif :** champ d'air persistant (vent, dépôt, diffusion), bruit de jour et de nuit, sols pollués, qualité de l'eau par plan d'eau (P5.7-D1, D4).
3. **Fichiers concernés :** `bench/environment.gd` (nouveau), `bench/city_life.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :** `_fx_coverage` (`city_life.gd:927`, remise à zéro de l'air l. 962, bruit routier l. 940-958) ; `_fx_stamp_buildings` (`city_life.gd:965`, sources l. 987-996) ; tampon des déchets (`city_life.gd:1096`) ; vue pollution (`city_life.gd:1560`).
5. **Modifications prévues :** passe horaire ; migration étape 11 ; nouvelles vues.
6. **Préconditions :** I-07-04.
7. **Dépendances :** I-06-03 (trafic par quartier).
8. **Risques :** coût ; parade : T-ENV-13, fil séparé seulement en cas de dépassement mesuré (`07_02` §10).
9. **Tests :** T-ENV-01 à 06, T-ENV-10, T-ENV-11, T-ENV-13, T-ENV-14.
10. **Critères d'acceptation :** air moyen à ± 10 % de la révision 17 sans vent ni trafic ni chauffage ; ≤ 2 ms par passe.
11. **Livrable :** `environment.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-07-06 — Épisodes extrêmes et exposition
1. **Identifiant :** I-07-06. P2.
2. **Objectif :** canicule, inondation, sécheresse (réglage « Réduits » par défaut) ; exposition × vulnérabilité → besoins de soins (P5.7-D3).
3. **Fichiers concernés :** `bench/climate.gd`, `bench/environment.gd`, `bench/institutions.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `_fx_networks` (`city_life.gd:1013`, consommation l. 1050-1084).
5. **Modifications prévues :** demande d'électricité selon la saison et la canicule ; inondation des cases basses et imperméables ; drapeau `catching_up` respecté.
6. **Préconditions :** I-07-05, I-05-03.
7. **Dépendances :** —
8. **Risques :** moyen.
9. **Tests :** T-OBL-11, T-INT-03, T-ENV-08, 09, 12.
10. **Critères d'acceptation :** critères des tests. Fin du lot L7.
11. **Livrable :** modifications et rapport de lot.
12. **Passage :** validation du lot L7.

### Lot L8 — Gouvernance (`05_08_GOUVERNANCE.md`)

#### I-08-01 — Budget en sections, tranches, fiscalité différée
1. **Identifiant :** I-08-01. P1.
2. **Objectif :** sections du budget, investissements de plus de 5 000 payés par tranches, impôt foncier, effets fiscaux différés d'un mois, borne unique 0 à 20 (P5.8-D1).
3. **Fichiers concernés :** `bench/ledger.gd`, `bench/city_life.gd`, `bench/game_scene.gd`, `bench/gestion.gd`.
4. **Fonctions concernées :** `_monthly_flows` (`city_life.gd:103`) ; `_change_tax` (`city_life.gd:848`) ; `_change_budget` (`city_life.gd:853`) ; `_pay` (`game_scene.gd:562`) ; annulation (`game_scene.gd:556`).
5. **Modifications prévues :** engagements et tranches ; chantier suspendu si une tranche est impossible ; migration étape 12 (partie budget).
6. **Préconditions :** lot L7 validé.
7. **Dépendances :** I-01-06.
8. **Risques :** moyen.
9. **Tests :** T-GOV-06 à 09, T-GOV-14.
10. **Critères d'acceptation :** bilan mensuel de la ville de référence à ± 5 %, hors impôt foncier.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

#### I-08-02 — Politiques municipales et dilemmes
1. **Identifiant :** I-08-02. P1.
2. **Objectif :** politiques stockées comme données (catalogue de 12), avec instruction, délai, tranches et résultat mesuré ; dilemmes branchés dessus ; type d'entreprise « Bâtiment et travaux » (P5.8-D2).
3. **Fichiers concernés :** `bench/policies.gd` (nouveau), `bench/missions.gd`, `bench/economy.gd`, `bench/city_life.gd`.
4. **Fonctions concernées :** `_choose` (`missions.gd:762`, argent l. 772, humeur l. 775, impôts l. 783-784) ; `_dilemmas` (`missions.gd:679`) ; `_month_update` (`city_life.gd:223`, contrats l. 229-231) ; `TYPES` (`economy.gd:18`) ; `apply_policy(fx)` (nouveau).
5. **Modifications prévues :** contrats convertis en politiques ; dilemme « canicule » déclenché par le climat simulé.
6. **Préconditions :** I-08-01.
7. **Dépendances :** I-03-01, I-07-04.
8. **Risques :** moyen.
9. **Tests :** T-OBL-12, T-INT-05, T-GOV-01 à 05, T-GOV-13.
10. **Critères d'acceptation :** critères des tests.
11. **Livrable :** `policies.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-08-03 — Administration, opinion, crises, tutelle, fin de partie
1. **Identifiant :** I-08-03. P1.
2. **Objectif :** administration (4 services, dossiers, délais), opinion par groupe et par quartier, consultations, pétitions, état de crise, tutelle au lieu de l'arrêt du jeu, seule fin de partie : la faillite durable (P5.8-D3, D4, D7).
3. **Fichiers concernés :** `bench/governance.gd` (nouveau), `bench/city_life.gd`, `bench/gestion.gd`, `bench/game_ui.gd`.
4. **Fonctions concernées :** faillite (`city_life.gd:297-305`) ; `_take_loan` (`city_life.gd:858`, refusé sous tutelle).
5. **Modifications prévues :** tutelle après 6 mois négatifs, levée après 3 mois positifs ; fin après 12 mois de tutelle sans redressement ; aucune fin dans les 30 jours qui suivent une migration.
6. **Préconditions :** I-08-02.
7. **Dépendances :** —
8. **Risques :** moyen.
9. **Tests :** T-GOV-10, 12, 20 ; T-SIM-08.
10. **Critères d'acceptation :** critères des tests ; jamais d'arrêt du jeu hors faillite durable.
11. **Livrable :** `governance.gd`, modifications, rapport.
12. **Passage :** validation.

#### I-08-04 — Vie politique et élections
1. **Identifiant :** I-08-04. P2.
2. **Objectif :** partis fictifs sur 7 axes municipaux, candidat créé par le joueur, promesses mesurables, vote selon les revendications réelles, deux tours, la liste élue donne la direction du mandat (P5.8-D2, D5, D6).
3. **Fichiers concernés :** `bench/politics.gd` (nouveau), `bench/missions.gd`, `bench/game_ui.gd`.
4. **Fonctions concernées :** `missions.on_day` (`missions.gd:425`) pour les objectifs du mandat ; `MAX_MISSIONS` (`missions.gd:6`).
5. **Modifications prévues :** mandat de 6 années de vie (18 jours) ; partis prédéfinis créés à la migration ; premier scrutin un mandat après le chargement.
6. **Préconditions :** I-08-03.
7. **Dépendances :** —
8. **Risques :** noms de partis qui ressembleraient à des partis réels ; parade : T-GOV-19, liste contrôlée.
9. **Tests :** T-GOV-11, 15 à 19, 21 ; T-SIM-07.
10. **Critères d'acceptation :** critères des tests ; la partie continue après une défaite. Fin du lot L8.
11. **Livrable :** `politics.gd`, modifications, rapport de lot.
12. **Passage :** validation du lot L8.

---

## 7. Lot L9 — Stabilisation

### I-09-01 — Rattrapage d'absence
1. **Identifiant :** I-09-01. P2.
2. **Objectif :** un jour de jeu par minute d'absence, 30 jours au plus, mode prudent, désactivable (modèle de temps du 10 décembre ; `07_02` §9.2).
3. **Fichiers concernés :** `bench/sim_clock.gd`, `bench/game_scene.gd`, `bench/game_ui.gd`, `bench/loading.gd`.
4. **Fonctions concernées :** `run_days(n)` (I-01-02) ; `_load` (`game_scene.gd:832`) ; écran d'attente `_loading`.
5. **Modifications prévues :** durée d'absence depuis `meta.saved_unix` ; 24 passes horaires d'agents par jour ; `catching_up` ; résumé final.
6. **Préconditions :** lot L8 validé.
7. **Dépendances :** I-01-08.
8. **Risques :** durée ; parade : 6 passes par jour si la cible n'est pas tenue.
9. **Tests :** T-SAV-11, T-SIM-09, T-PERF-06.
10. **Critères d'acceptation :** 30 jours en 10 s au plus sur le PC du propriétaire ; aucun épisode, crise ni dilemme démarré pendant le rattrapage.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

### I-09-02 — Équilibrage et tests de simulation
1. **Identifiant :** I-09-02. P1.
2. **Objectif :** remplacer les [PI] par des valeurs calibrées ; faire passer T-SIM-01 à 10 avec 5 graines (P8-D3).
3. **Fichiers concernés :** constantes des modules de simulation ; `outils/tests/test_v11_simulation.gd` (nouveau).
4. **Fonctions concernées :** aucune nouvelle ; seules des constantes changent.
5. **Modifications prévues :** chaque valeur changée est consignée avec sa justification dans le document de la dimension concernée.
6. **Préconditions :** lot L8 validé.
7. **Dépendances :** —
8. **Risques :** surcalibrage sur la ville de référence ; parade : 5 graines et 2 types de carte.
9. **Tests :** T-SIM-01 à 10.
10. **Critères d'acceptation :** tous les T-SIM réussis.
11. **Livrable :** tableau des valeurs calibrées et rapport.
12. **Passage :** validation.

### I-09-03 — Performances sur le PC du propriétaire
1. **Identifiant :** I-09-03. P1.
2. **Objectif :** vérifier `07_02` sur la machine cible et appliquer seulement les optimisations dont le seuil est dépassé (PF1 à PF7).
3. **Fichiers concernés :** selon les mesures ; candidats : `bench/gestion.gd` (onglet visible seulement), `bench/environment.gd` (fil séparé), `bench/game_scene.gd` (sauvegarde).
4. **Fonctions concernées :** `gestion._refresh` (`gestion.gd:242`) ; sauvegarde (`game_scene.gd:758`).
5. **Modifications prévues :** conditionnelles, chacune justifiée par une mesure.
6. **Préconditions :** I-09-02.
7. **Dépendances :** disponibilité du PC du propriétaire.
8. **Risques :** une optimisation qui casse le déterminisme ; parade : T-INT-09 relancé après chaque optimisation.
9. **Tests :** T-PERF-01 à 10.
10. **Critères d'acceptation :** T-PERF réussis sur le PC du propriétaire ; régressions documentées par rapport à L0 (cahier des charges §13.3).
11. **Livrable :** rapport de performances comparé à L0.
12. **Passage :** validation.

### I-09-04 — Version candidate
1. **Identifiant :** I-09-04. P0.
2. **Objectif :** livrer une version candidate validée (cahier des charges, lot L9).
3. **Fichiers concernés :** ensemble du projet ; `LISEZ-MOI.md` et `docs/` (mise à jour).
4. **Fonctions concernées :** aucune nouvelle.
5. **Modifications prévues :** documentation joueur (nouveaux écrans, réglages), export Windows.
6. **Préconditions :** I-09-01 à I-09-03.
7. **Dépendances :** —
8. **Risques :** faible.
9. **Tests :** campagne complète (12 tests existants, tous les tests v11, T-SIM, T-PERF), sauvegardes de tous les formats.
10. **Critères d'acceptation :** critères de sortie du cahier des charges §13.3 tous vérifiés ; registre des exécutions complet.
11. **Livrable :** archive de la version candidate et rapport final.
12. **Passage :** validation finale du propriétaire.

---

## 8. Lot L10 — Mode de création de carte (P3)

### I-10-01 — Mode de création de carte
1. **Identifiant :** I-10-01. P3.
2. **Objectif :** permettre au joueur de façonner sa carte (relief, eau, forêts) avant de fonder sa ville. C'est une demande du propriétaire antérieure au prompt maître, placée ici à la validation de la phase 2.
3. **Fichiers concernés :** `bench/city_terrain.gd`, `bench/city_data.gd`, `bench/game_scene.gd`, `bench/game_ui.gd`, `bench/save_migrations.gd`.
4. **Fonctions concernées :** `_generate_terrain` (`city_terrain.gd:105`, hauteurs l. 174-221) ; `MAP_TYPES` (`city_data.gd:130`) ; `_new_game` (`game_scene.gd:98`) ; `_load` (`game_scene.gd:868-877`, régénération depuis le type et la graine).
5. **Modifications prévues :**
   - type de carte « Personnalisée » ;
   - outils pinceau (monter, abaisser, aplanir, eau, forêt) sur les cases encore libres ;
   - la carte personnalisée est sauvegardée avec ses hauteurs, puisqu'elle ne peut pas être régénérée depuis une graine ; migration de format sans effet sur les cartes existantes.
   - Le détail des outils est à préciser avec le propriétaire avant le début [DÉC P9-D3].
6. **Préconditions :** I-09-04 (format de sauvegarde stabilisé).
7. **Dépendances :** —
8. **Risques :** faible pour la simulation ; poids du fichier (+ 16 Ko par grille de hauteurs [PI]).
9. **Tests :** sauvegarde et rechargement d'une carte personnalisée ; cartes de types existants inchangées ; `test_input` (nouveaux outils).
10. **Critères d'acceptation :** carte personnalisée identique après rechargement ; aucune différence pour les 6 types existants.
11. **Livrable :** modifications et rapport.
12. **Passage :** validation.

---

## 9. Correspondance avec les manques et constats

| Constat ou manque | Intervention |
|---|---|
| A3 / D2 (doublon `bad` et `hp`) | I-01-09 |
| A5 (repreneur immédiat) | I-03-03 |
| A7 (météo visuelle) | I-07-04 |
| A8 (écriture non atomique) | I-01-08 |
| A9 (trafic lu sans synchronisation) | I-01-10 |
| A11 (base64 vide) | I-01-01 |
| D3 (population unique) | I-02-02 |
| M1 (chômage et droits) | I-02-05, I-05-04 |
| M2 (proratisation) | I-01-03 |
| M3 (drapeau de rattrapage) | I-01-02, I-09-01 |
| M4 (facteur d'échelle) | I-01-06 |
| R4 (rendu non mesuré) | I-00-02 |
| Borne d'impôt 20 / 25, organisme réel nommé | I-01-01 |
| Gestion à 26 ms | I-09-03 |
| Captures d'interface | I-00-02 |
| Mode de création de carte | I-10-01 |

---

## 10. Points de décision

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P9-D1** | Numéro de format de sauvegarde pendant le développement | A : le format 11 arrive avec L1, puis chaque lot qui ajoute des données augmente le numéro (12, 13…) avec sa migration et ses tests ; B : un seul format 11 publié à la fin | **A** : chaque intervention reste petite, testée et réversible ; une sauvegarde faite entre deux lots reste chargeable |
| **P9-D2** | Points de restauration | A : dépôt git local à la copie de travail, jamais publié (GitHub reste à jour seulement si tu le demandes, décision D1), et une archive zip à la fin de chaque lot ; B : archives zip seulement, comme jusqu'ici | **A** : un retour en arrière par intervention et des différences lisibles, sans rien publier |
| **P9-D3** | Place du mode de création de carte | A : après la version candidate (L10), avec un échange préalable sur les outils ; B : juste après L1 | **A** : il dépend du format de sauvegarde, qui change à chaque lot jusqu'à L8 |

---

## 11. Ce que le développeur doit savoir, en résumé

- **Conserver :** le moteur, le rendu, la chaîne `game`, le trafic à agents, les bus, les secours, les réseaux, l'interface, les 12 tests existants et toutes les anciennes sauvegardes.
- **Corriger :** A3, A5, A7, A8, A9, A11, la borne d'impôt, l'organisme réel nommé.
- **Améliorer :** ménages, entreprises, logement, services, mobilité, satisfaction, budget, selon les documents 5.1 à 5.8.
- **Créer :** `sim_clock`, `registry`, `ledger`, `save_migrations`, `demography`, `institutions`, `aid_programs`, `mobility`, `logistics`, `social` (et `satisfaction`), `climate`, `environment`, `policies`, `governance`, `politics`, ainsi que les outils de test.
- **Où intervenir :** rubriques 3 et 4 de chaque fiche, et sections G des documents de dimension.
- **Comment les systèmes communiquent :** horloge à priorités et bus d'événements (`06_MATRICE_INTERACTIONS.md`).
- **Dans quel ordre :** §2.
- **Comment vérifier :** `08_PLAN_DE_TESTS.md` et rubriques 9 et 10 de chaque fiche.

**Décidé le 10 décembre 2026 : P9-D1 A, P9-D2 A, P9-D3 A (recommandations retenues). Validation finale du dossier le 10 décembre 2026.**
