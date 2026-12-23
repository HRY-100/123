# Lot L1 — Données communes : rapport de lot

Rédigé le 12 décembre 2026. Lot terminé, **validé le 12 déc. 2026 par le propriétaire** (« Validé, fais l'archive L1 »). La validation de I-01-11 vaut validation du lot (décision du propriétaire du 12 déc. : « Validé, lance I-01-08 I-01-09 I-01-10 I-01-11 »).

## 1. Ce que le lot devait faire

D'après la feuille de route (§4), à la fin de L1 le jeu se comporte comme la révision 17 du point de vue du joueur. Il y a trois exceptions voulues : le calendrier réel, la sauvegarde sûre et l'état des bâtiments. Les fondations communes aux lots suivants sont en place.

## 2. Les onze interventions

Toutes ont leur rapport dans `rapports/`, leur point de restauration `avant-…` et leur étiquette git.

1. **I-01-01 — Corrections ponctuelles** (validée le 11 déc.).
   - Borne d'impôt des dilemmes à 20.
   - Texte « canicule » sans organisme réel.
   - Sauvegarde d'une ville vide sans erreur.
2. **I-01-02 — Horloge et ordre quotidien fixe** (validée le 11 déc.).
   - `sim_clock.gd` : un seul ordonnanceur des étapes du jour et du mois, 6 ms par image au plus.
3. **I-01-03 — Calendrier réel** (validée le 11 déc.).
   - Mois de 28 à 31 jours, flux au prorata du mois.
4. **I-01-04 — Registre et identifiants stables** (validée le 11 déc.).
   - `registry.gd` : identifiants de bâtiments, personnes et ménages jamais réutilisés.
5. **I-01-07 — Générateurs aléatoires par système** (validée le 11 déc.).
   - Un générateur par système, semé depuis la graine de la partie.
   - T-INT-09 : deux parties identiques.
   - `test_phase3b` à graine fixée (option A).
6. **I-01-05 — Bus d'événements** (validée le 11 déc.).
   - Événements numérotés, abonnements, livraison par l'horloge, idempotence.
7. **I-01-06 — Grand livre** (validée le 12 déc.).
   - `ledger.gd`, seul écrivain de la caisse.
   - `test_phase45` corrigé (option A).
8. **I-01-08 — Sauvegarde au format 11** (validée le 12 déc., D-1 A, D-2 A).
   - Bloc « meta » avec empreinte, écriture sûre, migrations 1 → 11, réparation des références.
   - Correctif « employeur démoli » validé avec I-01-09.
9. **I-01-09 — État des bâtiments** (validée le 12 déc., D-3 A à D-6 A).
   - `hp` et `occ` (occupé, vacant, abandonné, condamné) remplacent `bad`.
   - Fin du déclin sans relais.
10. **I-01-10 — Instantané du trafic** (validée le 12 déc.).
    - Le fil principal ne lit plus les tableaux du fil de calcul du trafic.
11. **I-01-11 — Sauvegarde automatique et fenêtre réduite** (validée le 12 déc.).
    - Deux fichiers automatiques en rotation.
    - Fenêtre réduite à 20 images par seconde, rendu et 3D coupés.

## 3. Ce que le joueur voit changer depuis la révision 17

- **Calendrier :** de vrais mois de 28 à 31 jours.
- **Sauvegardes :**
  - format 11, écriture sûre (un arrêt pendant l'écriture ne perd plus la partie) ;
  - les anciennes sauvegardes restent chargeables ; une copie `.v10.json` de chaque ancienne sauvegarde est gardée ;
  - un fichier modifié hors du jeu demande confirmation.
- **Sauvegarde automatique :** à chaque fin de mois et en quittant, dans ses propres fichiers. Elle est désactivable.
- **Bâtiments :** ils peuvent être vacants, abandonnés puis condamnés et démolis (D-3 A). Le déclin mensuel aveugle de la révision 17 est retiré.
- **Fenêtre réduite :** le jeu continue à la même vitesse, en consommant beaucoup moins.
- **Le reste ne doit pas changer :** budget, journal et état de la ville ont été comparés à la révision précédente à chaque intervention concernée (comparaisons de 30 jours, budget sur 62 jours ; détails dans chaque rapport).

## 4. Conditions de livraison du lot (décision P8-D2, plan de tests §7)

**1. Tests du lot : tous réussis.** Dernière série complète, lancée un test à la fois (`journaux_I-01-11/serie/`) :
- i0101 10/10, i0102 15/15, i0103 15/15, i0104 17/17, i0105 22/22, i0106 23/23 ;
- i0107 9/9, i0108 35/35, i0109 20/20, i0110 8/8, i0111 25/25 ;
- T-INT-09 identiques ;
- `test_i0111_fenetre` sous écran virtuel : 7/7 après la correction de la 3D (§4 du rapport I-01-11) ;
- `test_i0111_fenetre` sans affichage : 8/8, puis 7/8 au passage suivant : le contrôle de congestion changeait de verdict d'un passage à l'autre. Après la décision D-7 A (contrôle de la cadence et du pas du trafic, congestion seulement notée) : **9/9** ; contre-épreuve : 2 échecs attendus (§6 bis du rapport I-01-11).

**2. Les 12 tests existants de la révision 17 :**
- `test_etat` RÉUSSI ;
- `test_run` et `test_compat` FIN ;
- `test_menages` 20/20 ;
- `test_phase2` 18/18, `test_phase3` 19/19, `test_phase3b` 26/26, `test_phase45` 29/29 ;
- `test_audit` sans verdict, par construction : `_end_of_day` 20,0 ms (12,5 ms à la révision 17, sur la même machine ; hausse non analysée dans ce lot) ;
- `test_input` 38/38 ;
- `test_ui` : 264 boutons, aucun sans action ; `test_ui_rapide` terminé. Dans les deux, les captures ne se font pas sans affichage, comme à la révision 17 : elles restent à faire sur votre PC.

Quatre de ces tests ont été modifiés pendant le lot, chaque fois avec votre accord et une justification écrite :
- `test_phase3b` : graine fixée (I-01-07, option A) ;
- `test_phase45` : case de valeur foncière > 0 (I-01-06, option A) ;
- `test_phase2` : `is_abandoned`, faillite sans dégradation (D-5 A, D-6 A) ;
- tests adaptés au format 11 (D-1 A).

**3. Invariants.**
- 9 des 12 sont actifs : INV-02, 04, 05, 06, 07, 08, 09, 10 et 12.
- INV-01, 03 et 11 seront activés par les lots qui en créent l'objet (I-02-02, I-03-01, I-07-02).
- Ils sont vérifiés chaque jour simulé dans `test_socle`, `test_i0101` à `test_i0107` et `test_menages`, tous verts.
- Les tests de sauvegarde I-01-08 à I-01-11 ne les vérifiaient pas. Une vérification dédiée a été faite pour ce rapport (§5).

**4. Contrôle du code :** 10 règles actives, 0 échec.

**5. Registre :** chaque série est recopiée dans `08_PLAN_DE_TESTS.md` (§8), avec date, machine et journal.

## 5. Sauvegardes : vérification de fin de lot

Vérification dédiée (`journaux_I-01-11/lot_L1/`), sur les trois sauvegardes de référence au format 10 (40, 1 388 et 1 391 bâtiments). `ville_7.json` est laissée de côté : elle est abîmée exprès, et son refus est vérifié par `test_i0108`. Pour chacune :
- chargement, avec migration 10 → 11 ;
- 35 jours de jeu, invariants vérifiés chaque jour ;
- sauvegarde au format 11, puis rechargement ;
- sauvegarde automatique, puis rechargement.

**Résultat : 27/27.** Les 9 invariants actifs tiennent à chaque étape, et chaque jour des 35 jours.

S'y ajoutent, dans la série :
- `test_i0108` 35/35 : écriture sûre, arrêt simulé à chaque étape, fichier modifié hors du jeu, anciens formats ;
- `test_i0111` 25/25 : rotation des fichiers automatiques, emplacements du joueur jamais touchés.

## 6. Décisions prises pendant le lot

- I-01-07 : option A (graine fixée dans `test_phase3b`).
- I-01-06 : option A (`test_phase45`, case de valeur foncière > 0).
- I-01-08 : D-1 A (tests adaptés au format 11), D-2 A (disposition gardée).
- I-01-09 : D-3 A (retrait du déclin sans relais), D-4 A, D-5 A, D-6 A, et le correctif de I-01-08.
- I-01-11, confirmé par vous le 12 déc. (« je prend tes recomandation ») :
  - « Continuer » reprend la sauvegarde automatique quand elle est la plus récente ;
  - 3D désactivée fenêtre réduite ;
  - **D-7 A :** T-PERF-07 jugé sur la cadence et le pas du trafic (± 1 %), congestion notée sans verdict.

## 7. Réserves et points ouverts à la fin du lot

**Mesures sur votre PC :**
- fenêtre réduite (`outils/mesure_fenetre.ps1`, réserve 4 de I-00-02) ;
- série 2 des mesures de rendu et `gpu.csv` ;
- `test_audit` ;
- captures de `test_ui`.

**Défauts intermittents connus :**
- **Plantage** `propagate_notification()` appelé depuis un autre fil, puis signal 11 : 5 fois, dont une au démarrage, hors Flânerie. Il existait avant L1.
- **`test_phase3` :** il donne parfois 17/19 (un employeur trop plein). Je pourrais proposer de fixer sa graine, mais cela demande votre accord.

**Constats :**
- dessins forcés (`force_draw`) de source non identifiée, probablement le module de terrain ;
- congestion très variable d'une journée à l'autre (pour L6).

**Reportés à un lot nommé :**
- lectures de `stat_stopped` hors de l'instantané (L6) ;
- calibrage de l'abandon des bâtiments (I-04-04) ;
- mois de 30 jours dans `citizens.gd:328`.

**Proposé et non ajouté :** le cas « employeur démoli » dans `test_i0108`.

**Pilote NVIDIA de 2021 :** mise à jour conseillée.

## 8. Archive de fin de lot (décision P9-D2 A)

À votre validation, comme pour L0 :
- étiquettes `I-01-11` et `L1` sur le commit validé ;
- archive `CITE-L1.zip` tirée de l'étiquette `L1` (`git archive`), avec son empreinte SHA-256 notée dans `ETAT_CONTINUITE.md`.

Elle n'est pas faite avant la validation.
