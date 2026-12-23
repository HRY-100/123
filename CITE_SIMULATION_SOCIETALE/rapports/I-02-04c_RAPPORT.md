# I-02-04c — Démographie en 4 tranches (lot L2, décisions D-31 A et D-32 A)

Rédigé le 13 décembre 2026. **Audit validé le 13 déc., options A pour D-40 à D-43** (« Je valide l'audit, options A pour D-40 à D-43 »). **Validée le 13 déc. avec l'option A pour D-44** (« Validez I-02-04c, option A pour D-44 ? »). Après validation : D-44 A appliquée à `test_i0102` (15/15 dans le projet). Étiquette `I-02-04c`. Réalisation et tests aux §9 à §13, validation au §14. Les §1 à §8 sont l'audit, inchangé.

Le nom « I-02-04c » est provisoire : le propriétaire peut le changer.

## 1. État initial et point de restauration

- I-02-04b validée le 13 déc., étiquette `I-02-04b` (commit ea82598).
- Lancement : « validez I-02-04b ? pose l'étiquette I-02-04b et lancer l'intervention D-31/D-32 (démographie en 4 tranches) ».
- Point de restauration : `avant-I-02-04c`, sur le commit ea82598.

## 2. Ce qu'on cherche

**D-31 A (validée avec I-02-04).** Découper en 4 tranches le traitement démographique du jour, comme le prévoit 05_01 §F.4. Mesuré à I-02-04 : 18 à 21 ms par jour à 10 000 personnes. Cela fait un à-coup d'une image entière à chaque jour de jeu.

**D-32 A.** Une personne qui change de ménage change de jour de traitement : 436 intervalles de 1 ou 2 jours et 126 de 4 à 6, sur 30 jours. Un intervalle de 1 ou 2 jours donne un tirage de trop dans l'année de vie (décès, naissance, transitions).

**Ce qui ne change pas.** T-DEM-13 (2 ms par jour à 10 000) reste en échec connu jusqu'à la mesure sur le PC du propriétaire (D-21 A, I-09-03). Le découpage étale le coût sur plusieurs images ; il ne le réduit pas.

## 3. Le traitement d'aujourd'hui

- Une seule étape d'horloge, « démographie », priorité 40, entre « ménages » (30) et « flotte » et « secours » (50).
- `on_day` fait tout à la suite :
  - changement d'année de vie ;
  - relevé des ménages du tiers du jour (`demo_snapshot`, ménages dont `hid` modulo 3 vaut le jour modulo 3) ;
  - puis, ménage par ménage : décès, passages d'âge, naissance, transitions.
- L'horloge (`sim_clock.gd`) a un budget de 6 ms d'étapes par image. Une étape plus longue ne se coupe pas : elle prend son image à elle seule.

## 4. Mesures (sondes dans la copie)

**Où part le temps** (`cout_par_poste.log`). Ville de 4 074 personnes, 12 jours, chronomètres dans `demography.gd`. Total : 19,4 ms par jour, ramené à 10 000. Par jour, à 4 074 personnes :
- transitions : 3,8 ms, dont départs du foyer 1,3 (13 par jour, 100 µs chacun), mises en couple 0,9 et séparations 0,8 ;
- naissances : 0,85 ms ;
- passages d'âge : 0,84 ms ;
- boucle des membres et tirages de décès : environ 1,5 ms ;
- décès : 0,19 ms ;
- relevé : 0,46 ms ;
- changement d'année : 0,47 ms.

Le coût est donc réparti partout. Aucun poste seul ne ramènerait le total à 2 ms.

**Découpage en 4 tranches contiguës**, chacune avec à peu près le même nombre de personnes (`tranches_4.log`) :
- à 10 000 personnes, la tranche 1 coûte 7 ms en moyenne, les tranches 2 à 4 environ 3,1 ms ;
- en jeu à ×8 pendant 40 s, la plus longue étape de démographie passe de 7,98 ms (code actuel, `tranches_code_actuel.log`) à 4,28 ms.

**Pourquoi la tranche 1 est plus lourde.**
- Le relevé mis dans une étape à part ne suffit pas : la tranche 1 reste à 5,9 ms contre 3 (`tranches_releve_a_part.log`).
- Les ménages répartis en alternance entre les tranches non plus : 5,5 ms contre 3,3 (`tranches_alternance.log`). Ce ne sont donc pas les ménages eux-mêmes.
- La cause : `citizens.on_day` (priorité 30) déclare chaque jour périmé le relevé des logements habitables (`_ids_n = -1`). La première recherche de logement de la démographie le refait donc entièrement, et elle tombe dans la tranche 1.
- Avec ce relevé fait dans l'étape « relevé » (`tranches_releve_et_logements.log`), à 10 000 personnes :
  - relevé : 3,4 ms en moyenne, 3,7 au plus ;
  - tranches : 3,0 à 3,5 ms en moyenne, 5,3 au plus.

**Résultats identiques au code actuel.** T-INT-09 (`determinisme_30j.gd`, 30 jours, sans image) donne un état final identique à celui du code actuel, pour les 4 tranches comme pour les 5 étapes (`comparaison_4_tranches.txt`, `comparaison_5_etapes.txt`). Les ménages sont traités dans le même ordre, avec les mêmes tirages.

**Jour de traitement (D-32).** Essai dans la copie : un ménage qui naît d'un autre reçoit un identifiant du même tiers que son ménage d'origine (`tirages_essai_D-41.log`, sonde d'I-02-04).
- Personnes qui ont changé de ménage, 30 jours : 173 intervalles irréguliers (1, 2, 4, 5 ou 6 jours) contre 562 avant, et 51 intervalles de 1 ou 2 jours contre 436.
- Ce qui reste vient des mises en couple : l'un des deux rejoint le ménage de l'autre et prend son jour.
- Personnes sans changement de ménage : toujours 3 jours.

**Autres étapes en jeu à ×8** (`etapes_jeu_x8_1.log`, `etapes_jeu_x8_2.log`, avec le découpage) :
- démographie : 2,6 à 3 ms au plus par étape ;
- « économie » : 6,2 à 8,6 ms ; « ménages » : 4,9 à 6,9 ms.
- Une fois sur deux, l'étape « missions » prend 42 ms : la plus longue image d'horloge passe à 44,6 ms. C'est hors de la démographie, et antérieur à cette intervention.

## 5. Décisions à prendre

**D-40 — Forme du découpage**

| Option | Contenu |
|---|---|
| **A (recommandée)** | 5 étapes d'horloge à la priorité 40, dans cet ordre. D'abord « démographie : relevé » : changement d'année, relevé du tiers du jour, relevé des logements habitables. Puis 4 tranches contiguës, avec à peu près le même nombre de personnes. Mêmes ménages, même ordre, mêmes tirages : résultats identiques au code actuel (mesuré sur 30 jours). Format de sauvegarde inchangé : les étapes d'un jour sont toujours finies avant une sauvegarde. `on_day()` est gardé pour les tests ; il enchaîne les 5 étapes. `cost_us` reste le coût du jour entier |
| B | Cadence `hour`, au mot près de 05_01 §F.4 : tranches à 4 heures simulées. Nouvelle cadence dans l'horloge ; les tranches passent entre les étapes d'autres jours. L'ordre change, et les résultats aussi |
| C | Tranches en alternance (un ménage sur 4). Même équilibre que A une fois le relevé des logements déplacé, mais les résultats changent |

**D-41 — Jour de traitement régulier (D-32)**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Un ménage né d'un autre reçoit un identifiant du même tiers que son ménage d'origine. Cela vaut pour le départ du foyer, la séparation et les copies détachées d'un ménage pondéré. Le registre saute alors 1 ou 2 numéros. Format de sauvegarde inchangé. Mesuré : 173 intervalles irréguliers au lieu de 562. Reste les mises en couple |
| B | Champ « tiers » explicite par ménage, sauvegardé dans une clé facultative (absent : `hid` modulo 3). Même effet que A, mais touche la sauvegarde |
| C | A, plus une garde par personne : au plus un tirage par année de vie, même après une mise en couple. Il faut un tableau par personne, sauvegardé |

**D-42 — Contrôle de coût dans le nouveau test**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Le nouveau test vérifie que chaque étape de démographie coûte en moyenne au plus 6 ms (le budget de l'horloge par image), ramené à 10 000 personnes, sur la machine de travail. Mesuré : 3,0 à 3,5 ms. T-DEM-13 reste tel quel (D-21 A) |
| B | Pas de contrôle de coût dans le nouveau test ; T-DEM-13 seul, en échec connu |

**D-43 — Pic de 42 ms de l'étape « missions »**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Constat inscrit, à traiter avec les performances (I-09-03) ou à la prochaine intervention qui touche les missions |
| B | Courte intervention séparée avant I-02-05 |

## 6. Tests proposés (à faire après validation)

**Nouveau test `test_i0204c` :**
- les 5 étapes sont inscrites dans l'ordre, à la priorité 40, entre « ménages » et « flotte » ;
- chaque jour, chaque ménage du tiers du jour est traité une fois et une seule ;
- un jour rejoué n'est pas traité deux fois ;
- `on_day()` donne le même résultat que les 5 étapes de l'horloge ;
- une personne qui quitte le foyer, ou qui se sépare, est traitée de nouveau 3 jours plus tard (D-41) ;
- le contrôle de coût de D-42.

**Ordre de réalisation :** D-40 d'abord, avec contrôle d'identité par T-INT-09 contre le code actuel. Ensuite D-41, qui change les résultats par construction.

**Contre-épreuve :** défauts remis un par un (tranche sautée, tranche traitée deux fois, identifiant d'un autre tiers).

**Série complète, puis** T-INT-09, fenêtre, saisie, contrôle du code.

## 7. Mesures exécutées pendant l'audit

Aucun test du projet n'a été lancé : le code n'a pas changé. Les sondes ont tourné une par une. Journaux dans `journaux_I-02-04c/audit/` :
- `sonde_cout.gd` et `cout_par_poste.log` : coût par poste ;
- `sonde_tranches.gd` et `tranches_*.log` : coût par tranche et en jeu à ×8 ;
- `etapes_jeu_x8_*.log` : étapes les plus longues en jeu ;
- `determinisme_*.log` et `comparaison_*.txt` : contrôle d'identité ;
- `sonde_tirages.gd` (sonde d'I-02-04) et `tirages_essai_D-41.log` : intervalles de tirage ;
- `prototype.diff` : le prototype complet de la copie (D-40 A et D-41 A), sans les lignes de sonde.

## 8. Points ouverts

- Les mesures portent sur une ville de 4 000 personnes, ramenées à 10 000. La mesure réelle à 10 000 et à 25 000 enregistrements est prévue sur le PC du propriétaire (I-09-03).
- Après cette intervention : I-02-05 (arrivées et départs par ménage), dernière intervention du lot L2.

## 9. Réalisation (après validation de l'audit)

Validation : « Je valide l'audit, options A pour D-40 à D-43 », le 13 déc.

**D-40 A — 5 étapes d'horloge** (commit e4a9eea).
- `bench/demography.gd` :
  - `on_part(q)` fait une étape : q = −1 pour le relevé (changement d'année, relevé du tiers du jour, coupures, relevé des logements habitables), q = 0 à 3 pour la tranche q ;
  - `_cut_parts()` coupe le relevé aux limites des ménages, avec à peu près le même nombre de personnes par tranche ;
  - une tranche n'est faite que le jour du relevé, une seule fois et dans l'ordre (`_part_next`) ;
  - `on_day()` est gardé : il enchaîne les 5 étapes (tests) ;
  - `cost_us` reste le coût du jour entier ; `part_us` donne celui de chaque étape.
- `bench/city_life.gd` : 5 abonnements à la priorité 40, « démographie : relevé » puis « démographie 1/4 » à « 4/4 ».
- `bench/citizens.gd` : `refresh_homes()`, appelé au relevé, refait le relevé des logements s'il est périmé.
- Contrôle avant D-41 : T-INT-09 (30 jours, sans image) **IDENTIQUES** au code actuel (`c4_ref` / `c4_d40`, `journaux_I-02-04c/realisation/`).

**D-41 A — même tiers** (commit 77b5f86).
- `bench/households.gd` : `add()` prend deux paramètres facultatifs, `tier` et `tiers`. Avec `tier` ≥ 0, de nouveaux identifiants sont tirés jusqu'à ce que `hid` modulo `tiers` vaille `tier`. Le registre saute alors 1 ou 2 numéros.
- `bench/citizens.gd` : `_detach` (copies détachées d'un ménage pondéré) et `new_household_for` (départ du foyer, séparation) demandent le tiers du ménage d'origine.
- Format de sauvegarde inchangé.

**D-42 A.** Contrôle de coût dans le nouveau test (§10). T-DEM-13 n'est pas modifié.

**D-43 A.** Aucun code. Le pic de l'étape « missions » est inscrit comme constat pour I-09-03 (§13).

## 10. Tests exécutés

Tous sur la machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2), un test à la fois.

**Nouveau test `test_i0204c`** (15 contrôles, emplacement 6, arbre en pause pendant les essais) :
- les 5 étapes, dans l'ordre, à la priorité 40, entre « ménages » et « flotte » ;
- un jour par l'horloge : chaque étape faite une fois, dans l'ordre ;
- `cost_us` = somme des 5 étapes ;
- un jour rejoué (`on_day`, puis les 5 étapes) ne change rien ;
- un jour par les 5 étapes donne le même état qu'un jour par **l'ancien traitement en un seul passage** (recopié dans le test). Cela prouve que chaque ménage du tiers est traité une fois, dans le même ordre, avec les mêmes tirages ;
- `on_day()` en une fois donne le même état que les 5 étapes ;
- le relevé contient chaque ménage du tiers du jour une fois et une seule ;
- les 4 tranches sont contiguës, coupées aux limites des ménages, équilibrées (par exemple 351, 351, 350 et 347 personnes) ;
- étapes appelées dans le désordre ou en double : refusées, même état ;
- D-41 : 12 familles et 12 couples forcés ; 12 ou 13 départs du foyer et 10 ou 11 séparations selon le passage, tous du tiers d'origine ;
- D-41 : une personne partie est traitée de nouveau 3 jours après son départ (décès forcé) ;
- D-41 : tous les ménages nés pendant l'essai (369 à 402 selon le passage) sont du tiers d'origine ;
- D-42 : coût moyen de chaque étape ≤ 6 ms ramené à 10 000.

Passages :
- essai 1 : 12/15. Un seul départ forcé dans une ville presque pleine : il a échoué faute de logement. Le test force désormais 12 familles et 12 couples, et contrôle ceux qui partent (`mise_au_point/`) ;
- essai 2 : 15/15 ; série : 15/15.

**Contre-épreuve** (`contre_epreuve/`), un défaut à la fois dans la copie :

| Défaut | Résultat |
|---|---|
| 1. une tranche oubliée par l'horloge | 7 échecs |
| 2. garde des tranches retirée (tranche refaite ou dans le désordre) | 2 échecs |
| 3. tout le relevé dans la dernière tranche | 2 échecs |
| 4. identifiant pris sans tenir compte du tiers | 4 échecs |
| 5. tranches en priorité 45 | 1 échec |

Les 5 défauts sont repérés.

**Série complète dans le projet** (`serie/resume.txt`) : 27 tests, dont `test_i0204c`.
- Vert, sauf :
  - `test_i0102` : **11/15**. Les 4 échecs portent sur la liste attendue des étapes du jour, qui ne connaît qu'une étape « démographie ». L'audit ne l'avait pas prévu. → **D-44** (§12) ;
  - `test_i0203` : 38/40. Échecs connus : T-DEM-13 (23,7 ms, D-21 A) et natalité de T-DEM-09 (5,7 ‰, D-30). La mortalité passe à ce passage (13,2 ‰ à I-02-04b).
- `test_i0204` 30/30 : le saut d'identifiants de D-41 ne le gêne pas.
- T-INT-09 (deux parties de 30 jours, sans image) : **IDENTIQUES**.
- `test_i0111_fenetre` 9/9 sans affichage et 7/7 sous écran virtuel ; `test_input` 38/38 ; contrôle du code : 13 règles actives, 0 échec.
- `test_audit` : `_end_of_day` 21,7 ms (24,4 à I-02-04b).

**Coût en jeu.** Dans `test_i0102`, en images réelles à ×8, la plus longue étape de démographie passe de 7,05 ms (série d'I-02-04b) à 2,1 ms. La plus longue image d'horloge passe de 7,06 à 6,26 ms.

**T-DEM-13, avant et après** (`mesure_T-DEM-13/`) : `test_i0203` dans la copie, code `avant-I-02-04c` puis code actuel, deux fois en alternance.
- Avant : 17,45 et 16,76 ms à 10 000.
- Après : 21,71 et 17,89 ms.
- L'écart moyen (+2,7 ms) est du même ordre que la variation d'un passage à l'autre. Hypothèse non vérifiée : le relevé des logements est maintenant toujours compté dans la démographie, alors qu'avant il pouvait l'être ailleurs.
- La mortalité de T-DEM-09 a échoué de justesse une fois sur deux dans chaque version (13,0 ‰ après ; mortalité des 6 premières années de vie avant). Ce contrôle oscille autour de sa limite ; ce n'est pas un effet de cette intervention.

**Essai de D-44 A dans la copie** (`serie/essai_D-44_A_test_i0102_copie.log`) : `test_i0102` 15/15, T-PERF-02 à 5,89 ms. Le projet garde le test d'origine.

## 11. Critères

- 5 étapes à la priorité 40, résultats identiques au code d'avant (D-40) : **tenu** (T-INT-09 IDENTIQUES, `test_i0204c`).
- Plus d'à-coup d'une image entière : **tenu** en jeu (plus longue étape 7,05 → 2,1 ms à ×8).
- Ménage né d'un autre au même tiers (D-41) : **tenu**, aucun ménage d'un autre tiers sur 369 à 402 par passage.
- Coût moyen par étape ≤ 6 ms à 10 000 (D-42) : **tenu**, mais avec une marge variable. Moyennes de 3,4 à 3,8 ms aux essais 1 et 2, de 4,5 à 5,6 ms dans la série.
- Tests existants inchangés : **sauf `test_i0102`**, en attente de D-44.

## 12. Décision D-44 (option A retenue, §14)

**D-44 — `test_i0102` (test existant) : les 5 étapes de démographie dans l'ordre quotidien**

`test_i0102` (I-01-02) compare l'ordre exact des étapes du jour à une liste, à ×1, à ×8 et avec `run_days`. La liste a une seule étape « démographie » (D-19 A, I-02-03). Le test échoue donc à 4 contrôles sur 15, uniquement sur cette liste. Proposition : `serie/proposition_D-44_test_i0102.diff`.

| Option | Contenu |
|---|---|
| **A (recommandée)** | Remplacer « démographie » par les 5 noms dans la liste, et décaler de 4 la place de « fin de mois » (8 → 12). 3 lignes, comme D-19. Le test vérifie alors que les tranches passent dans l'ordre en images réelles, ce que `test_i0204c` ne fait pas. Essayé dans la copie : 15/15 |
| B | Dans `noms_du_jour`, regrouper les étapes « démographie… » qui se suivent en une seule. La liste ne change pas, mais l'ordre des tranches n'est plus vérifié |
| C | Ne rien changer : 4 échecs connus |

## 13. Points ouverts

- **D-44** : option A retenue et appliquée (§14).
- **D-43 A, constat pour I-09-03** : une fois sur deux à ×8, l'étape « missions » a pris 42 ms pendant l'audit. La plus longue image d'horloge passait alors à 44,6 ms. C'est hors de la démographie et antérieur à cette intervention.
- **T-DEM-13** reste en échec connu (D-21 A) jusqu'à la mesure sur le PC du propriétaire (I-09-03).
- **T-DEM-09** : la mortalité et la natalité oscillent autour de leurs limites d'un passage à l'autre (D-30), avec ou sans cette intervention.
- **D-42** : le contrôle de 6 ms a passé à chaque passage, mais la série a donné jusqu'à 5,6 ms de moyenne pour une étape. Sur une machine plus chargée, il pourrait échouer sans défaut du code.
- Les mises en couple changent toujours le jour de traitement de la personne qui rejoint l'autre ménage (D-41, reste mesuré : 173 intervalles irréguliers au lieu de 562 sur 30 jours).
- Ensuite : I-02-05 (arrivées et départs par ménage), dernière intervention du lot L2, seulement sur demande.

## 14. Validation

- Le 13 déc. : « Validez I-02-04c, option A pour D-44 ? ».
- **D-44 A** : les 3 lignes de `test_i0102` sont appliquées dans le projet. Elles sont identiques à celles essayées dans la copie (vérifié avec `cmp`).
- `test_i0102` relancé dans le projet : **15/15** ; T-PERF-02 mesure 5,74 ms (`journaux_I-02-04c/validation/test_i0102_D-44_A.log`). Aucun autre test relancé.
- Étiquette `I-02-04c`.
- Restent ouverts : T-DEM-13 (D-21 A, I-09-03) ; T-DEM-09 (D-30) ; le pic de l'étape « missions » (D-43 A, I-09-03) ; la marge du contrôle de 6 ms (D-42).
- Suite du lot L2 : I-02-05 (arrivées et départs par ménage), seulement sur demande.
