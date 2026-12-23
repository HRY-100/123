# Rapport d'intervention I-01-02 — Horloge et ordre quotidien fixe

Date : 11 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

Lancée sur décision du propriétaire **sans les mesures de référence de son PC** (précondition de la feuille de route levée par sa décision) : toutes les comparaisons de performance sont faites sur la machine de travail.

## 1. État initial et point de restauration

- Départ : commit de validation de I-01-01, copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-02`. Retour arrière : `git checkout avant-I-01-02 -- bench/ outils/tests/forcer.gd` puis supprimer `bench/sim_clock.gd`.

## 2. Ce qui change

1. **`bench/sim_clock.gd` (nouveau, environ 130 lignes)** : un seul ordonnanceur des traitements quotidiens et mensuels.
   - `subscribe(cadence, priorité, nom, fonction)` ; cadences « jour » et « mois » (la fin de mois s'exécute le dernier jour du mois, à sa priorité).
   - `advance()` à chaque image : à chaque changement de jour, les étapes sont mises en file dans l'ordre et exécutées au fil des images avec un **budget de 6 ms par image** [PI]. Une étape n'est jamais coupée ; avant chaque étape, l'horloge estime sa durée par la précédente et la reporte à l'image suivante si le budget serait dépassé.
   - `run_days(n)` (tests, futur rattrapage d'absence), `flush()`, `run_day_steps()` (outils de mesure), mesures (`max_frame_us`, durée de chaque étape), journal des étapes (tests).
   - Aucune règle métier. Le temps (`_time`) reste tenu par le jeu, comme avant.
2. **`bench/city_life.gd`** : `_end_of_day` devient une liste d'abonnements (`_subscribe_day_steps`), avec les priorités de la phase 6 (§2.2). Le contenu de chaque étape est exactement celui de l'ancien `_end_of_day` :

| Priorité | Étape | Avant |
|---|---|---|
| 20 | économie (`economy.on_day`) | une image après la fin de journée (`_eco_due`) |
| 30 | ménages (`citizens.on_day`) | 4e |
| 50 | flotte, puis secours | 5e, 6e |
| 60 | événements du jour (`_monthly_events(1/30)`) | 2e |
| 78 | budget du jour (1/30 du bilan), puis missions | 1er, 3e |
| 79 | fin de mois (le 30e jour) | juste après la journée |
| 80 | résumé de la semaine, puis Gestion | 7e, 8e |

   `_end_of_day()` est gardée pour les outils de mesure : elle exécute d'un coup toutes les étapes du jour, sans la fin de mois.
3. **`bench/game_scene.gd`** : création de l'horloge et abonnement au démarrage ; la boucle des jours et `_eco_due` sont remplacées par `_clock.advance()` ; une sauvegarde termine d'abord la journée en cours (`flush`), pour écrire un état cohérent.
4. **`bench/city_data.gd`** : la variable `_eco_due` disparaît, remplacée par `_clock`.
5. **Outils** : `forcer.gd` (`jour` passe par `run_days`) ; nouveaux `test_i0102.gd` et `comparaison_30j.gd`.

**Format de sauvegarde inchangé** : l'horloge ne sauvegarde rien de plus (le jour se recalcule depuis `_time`, comme avant).

## 3. Ce qui n'a pas été changé (volontairement)

- Les « effets de la ville » (couvertures, réseaux, foncier…) restent déclenchés chaque seconde de temps réel, en 8 étapes. Les passer en temps simulé (objectif C5 de la cartographie) multiplierait leur coût par 8 à × 8 et changerait leur comportement : ce n'est pas dans les modifications prévues de I-01-02. À décider plus tard.
- La croissance de la ville (`_advance_city`, migrations, chantiers) reste à chaque image, en temps simulé, comme avant.

## 4. Tests réellement exécutés

### 4.1 Comparaison sur 30 jours (critère : ± 2 % de la révision 17)

Ville de référence, temps de jeu gelé, 30 jours enchaînés (`comparaison_30j.gd`). Deux passages avant la modification (`rev17_a`, `rev17_b`, ordre de la révision 17), deux après (`horloge_a`, `horloge_b`). 12 indicateurs chaque jour (habitants, agents, ménages, actifs, employés, logements, emplois, satisfaction, argent, bâtiments, entreprises ; chômage à part).

- Écart maximal, tous jours et indicateurs confondus, entre l'ancien et le nouvel ordre : **1,83 %** (ménages au jour 1). Chômage : 0,29 point au plus.
- Écart entre deux passages du **même** code : 0,70 % (ancien), **1,83 %** (nouveau). Les écarts dus à la modification sont donc du même ordre que la variation naturelle d'un passage à l'autre (création des agents en temps réel).
- Jour 30 : habitants 4 006 partout ; argent 456 441 à 456 443 ; entreprises 543 partout ; ménages 1 741–1 751 avant, 1 719–1 732 après.
- **Critère atteint**, de peu sur les ménages (1,83 % pour 2 % permis).

### 4.2 `test_i0102` : **15 réussis, 0 échec** (version finale)

- Ordre d'un jour identique à la table du §2, avec `run_days`, en images réelles à × 8, et à × 1. **Même ordre quelle que soit la vitesse.**
- T-INT-10 (mécanisme) : une donnée écrite à la priorité 40 est vue le jour même par 45 et le lendemain seulement par 20.
- Fin de mois : une seule fois, le 30e jour, entre missions et résumé.
- Sauvegarde au milieu d'une journée commencée : la journée est terminée avant l'écriture ; rechargement sans étape en double.
- Invariants actifs : aucun échec.
- **T-PERF-02** : temps d'horloge maximal par image **5,67 ms** (version finale). Au premier passage : 6,01 ms, quand l'étape « économie » a duré à elle seule 6,01 ms (une étape n'est jamais coupée).

Durées des étapes mesurées sur la machine de travail (ville de référence, 4 000 habitants) : économie 5,7 à 6,0 ms ; ménages 4,0 ms ; événements 2,7 ms ; budget 2,1 ms ; missions 1,7 à 1,8 ms ; les autres moins de 0,1 ms. Une journée s'étale donc sur 4 à 5 images, soit moins de 0,1 s.

### 4.3 Tests existants (passages un par un)

- `test_socle` 15/15 ; `test_i0101` 10/10 ; `test_etat` réussi ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_run` « TEST FIN » ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase3b` 26/26 ; `test_phase45` 29/29 ; aucune erreur de script.
- `test_input` (écran virtuel 1920 × 1080) : premier passage, 35 contrôles réussis puis **plantage de Godot** à l'entrée en Flânerie (« The caller thread can't call the function propagate_notification() », signal 11) ; relancé : **38/38**. Plantage non reproduit, dans une partie sans lien avec l'horloge ; à surveiller.
- `test_audit` : `_end_of_day` 19,2 ms au lieu de 12,7 ms. Ce n'est pas un ralentissement : l'ancien `_end_of_day` ne contenait pas l'économie (faite à l'image suivante), la nouvelle mesure l'inclut (environ 6 ms). En jeu, ces étapes sont réparties sur plusieurs images (§4.2). `_end_of_month` 3,8 ms (3,7 avant).
- Contrôle du code : 2 règles actives, 0 échec.
- Non relancés : `test_ui`, `test_ui_rapide` (captures, sans carte graphique).

Journaux : `rapports/journaux_I-01-02/` (dont les 4 CSV de la comparaison).

## 5. Critères d'acceptation

- Indicateurs à ± 2 % de la révision 17 après 30 jours : **atteint** (1,83 % au plus, voir §4.1).
- Aucune image avec plus de 6 ms d'étapes d'horloge : **atteint sur la version finale (5,67 ms)** ; dépassé de 0,01 ms au premier passage par une étape seule. Sur le PC du propriétaire, non mesuré.
- Même résultat à × 1 et à × 8 : **atteint pour l'ordre des étapes** (identique). Les valeurs simulées ne sont pas comparées entre × 1 et × 8 : le trafic et la création des agents dépendent du temps réel.

## 6. Risques restants

- L'étape « économie » est proche du budget à elle seule (5,7 à 6 ms à 4 000 habitants) ; elle le dépassera dans une plus grande ville. Une étape ne pouvant être coupée, il faudra la scinder ou l'alléger plus tard.
- Plantage unique de `test_input` (§4.3), non reproduit.

## 7. Validation demandée

Valider I-01-02. Interventions suivantes prévues : I-01-03 (calendrier réel), I-01-04 (registre), I-01-07 (générateurs aléatoires), dans cet ordre.
