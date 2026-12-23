# Rapport d'intervention I-01-03 — Calendrier réel et proratisation

Date : 11 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

## 1. État initial et point de restauration

- Départ : commit de validation de I-01-02, copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-03`. Retour arrière : `git checkout avant-I-01-03 -- bench/ outils/tests/` puis supprimer `outils/tests/test_i0103.gd`.

## 2. Ce qui change

1. **Vrais mois** (`bench/sim_clock.gd`) : table des 12 mois (31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31 ; pas d'année bissextile). La partie commence le 1er janvier (jour 0).
   - Le calendrier part d'un repère : le numéro du mois en cours (`_month_index`, qui existait déjà) et son premier jour (`_month_start`, nouveau). Les autres mois se déduisent de la table.
   - Nouvelles fonctions de l'horloge : `calendar(jour)`, `month_length(mois)`, `month_length_of_day(jour)`, `is_month_end(jour)`, `day_of_month(jour)`, `month_of_year(jour)`.
   - La fin de mois (priorité 79) suit maintenant les vrais mois au lieu de « tous les 30 jours ».
2. **Proratisation (manque M2)** : chaque jour reçoit 1 / (nombre de jours du mois en cours), au lieu de 1/30 :
   - budget du jour (`_day_flows`) ;
   - événements du jour (`_day_events`, usure comprise) ;
   - comptes des entreprises (`economy.gd`, longueur du mois lue une seule fois par jour) ;
   - migrations (`_advance_city`, fraction de mois écoulée).

   Sur un mois complet, la somme vaut donc exactement un mois, que le mois ait 28 ou 31 jours.
3. **Date affichée sans année** : « mercredi 2 janvier, 08 h » au lieu de « mercredi 2 janvier 2028, 08 h ». La semaine de 7 jours ne change pas.
4. **Constante `DEMO_YEAR_DAYS = 3`** (une année de vie = 3 jours de jeu), déclarée dans `city_data.gd`. Elle n'est encore utilisée nulle part : elle servira à partir du lot L2.
5. **`DAYS_PER_MONTH = 30`** ne sert plus qu'à relire les anciennes sauvegardes. Une nouvelle règle bloquante du contrôle du code (**C-10**) refuse tout autre usage.
6. **Sauvegarde** : nouvelle clé `"month_start"`. Le format reste le **10**, car la révision 17 ignore une clé qu'elle ne connaît pas. Le passage au format 11 reste prévu pour I-01-08.
7. **Relecture d'une sauvegarde sans `"month_start"`** (révision 17 et avant), selon la règle de `07_01` §8 :
   - le rang du jour dans l'ancien mois de 30 jours est gardé ;
   - s'il dépasse le dernier jour du vrai mois, il est ramené à ce dernier jour, et la fin de mois a lieu le lendemain ;
   - si le numéro de mois enregistré est absent ou ne correspond pas au jour, il est recalculé à partir du jour.

### Une précision sur le « jour » de la fin de mois

La révision 17 a une convention que je garde telle quelle. Les étapes du jour d sont faites quand l'horloge entre dans le jour d, et elles terminent la journée d − 1. Ainsi, avant, la fin de janvier était faite en entrant dans le jour 30, que la date affichait déjà comme « 1 février ».

Avec les vrais mois, la fin de janvier est faite en entrant dans le jour 31, soit le 1er février, après le 31 janvier. Les flux d'une journée sont comptés dans le mois de cette journée.

### Écarts avec la conception

- La conception (`07_01` §8) range le numéro du mois et son premier jour dans un bloc `clock` de la sauvegarde au format 11. En attendant I-01-08, ils restent des variables du jeu (`_month_index`, `_month_start`) et sont sauvegardés à plat. L'horloge les lit.
- Le jour du mois s'affiche « 1 mars », pas « 1er mars », comme avant. C'est à changer si vous le souhaitez.

## 3. Ce qui n'a pas été changé (volontairement)

- `citizens.gd:328` : le nombre de déménagements du jour vaut « ménages / 30 ». C'est un taux mensuel caché, mais ce n'est ni un flux d'argent ni une étape de l'horloge. Je ne l'ai pas modifié : **à décider**. Le changer ferait varier légèrement le nombre de déménagements selon le mois (de 28/30 à 31/30).
- Les « effets de la ville » en temps réel et la croissance des bâtiments : inchangés (même raison qu'en I-01-02).

## 4. Tests réellement exécutés

Tous les tests ont été lancés un par un, sur la version finale. Journaux : `rapports/journaux_I-01-03/`.

### 4.1 `test_i0103` (nouveau) : **15 réussis, 0 échec**

- **Calendrier seul**, du jour 0 au jour 399 : jour du mois, mois et longueur justes chaque jour. Fins de mois aux jours 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365 et 396, c'est-à-dire au début de chaque mois.
- **Douze mois en jeu** (366 jours enchaînés, 4,9 s) :
  - la date affichée est juste chaque jour, sans année ;
  - une seule fin de mois par mois, au bon jour ;
  - les invariants actifs sont vrais.
- **Flux** : pour chacun des 12 mois complets, de 28 à 31 jours, la part reçue par les étapes quotidiennes totalise exactement un mois (écart inférieur à 10⁻⁹).
- **Migration**, 6 cas : jour 59 du mois 1 → 28 février ; jour 45 → 16 février ; jour 30 → 1er février ; jour 29 du mois 0 → 30 janvier ; jour 95 → 6 avril ; numéro de mois absent au jour 400 → 11 février.
- **T-SAV-10 de bout en bout** :
  - une vraie sauvegarde, au format 10, a été privée de `"month_start"` et placée au 29e jour du mois 1, avec un emprunt de 3 mensualités ;
  - relue, elle s'ouvre au **28 février** ;
  - le lendemain : **une** fin de mois, le 1er mars, et **une** mensualité payée (3 → 2) ;
  - 31 jours plus tard : **une** fin de mois, le 1er avril, et une mensualité de plus (2 → 1).
  - **Aucune échéance perdue ni doublée.**
- Une sauvegarde au nouveau format relit `"month_start"` tel quel.

Constat en écrivant ce test (**présent avant I-01-03**) : `run_days` enchaîne les jours sans faire passer d'image, alors que le contrôle des emplois des habitants (`citizens._check_work`) n'est fait qu'à l'image. Si des bâtiments disparaissent pendant une longue série de jours, des habitants peuvent garder un emploi dans un bâtiment supprimé (invariant INV-04) jusqu'à l'image suivante.

J'ai vérifié sur le code de I-01-02, avec la même course de 366 jours : l'échec y apparaît aussi (au jour 90). En jeu, les images passent, donc le défaut ne se voit pas. Il compte en revanche pour le futur rattrapage d'absence, qui utilisera `run_days`. Le test laisse passer 10 images avant de vérifier les invariants.

### 4.2 Tests existants

- `test_socle` 15/15 ; `test_i0101` 10/10 ; `test_etat` 10 contrôles OK, aucun échec ; `test_run` « TEST FIN » ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase3b` 26/26 ; `test_phase45` 29/29.
- `test_input` (écran virtuel 1920 × 1080) : 38/38 au premier passage.
- `test_i0102` 15/15 : il est adapté au calendrier réel (la fin de mois tombe au début du mois suivant). Le temps d'horloge maximal par image est de **5,77 ms**.

  Lors d'un passage intermédiaire, l'étape « économie » a pris 9,56 ms. La cause est probablement la charge de la machine, mais ce n'est pas vérifié. Ce passage restait conforme au test, qui admet qu'une étape seule dépasse le budget.
- `test_audit` : `_end_of_day` 18,3 ms (19,2 en I-01-02), `_end_of_month` 3,6 ms (3,8).
- Contrôle du code : **3 règles actives** (C-08, C-09, C-10), 0 échec.
- Aucune erreur de script dans les journaux.
- Non relancés : `test_ui` et `test_ui_rapide`, qui font des captures et demandent une carte graphique.

### 4.3 Comparaison sur 30 jours (information, pas un critère de I-01-03)

J'ai fait deux passages du nouveau code (`calendrier_a`, `calendrier_b`) et je les ai comparés aux deux passages de I-01-02 (`horloge_a`, `horloge_b`). L'écart est calculé de la même façon pour toutes les paires :

- entre deux passages du même code : 1,80 % (I-01-02) et 2,06 % (I-01-03), sur les employés au jour 19 ;
- entre I-01-02 et I-01-03 : 1,72 % au plus (ménages au jour 1) et 1,39 % (emplois au jour 7).

Au jour 30 :

| Indicateur | Avant | Après |
|---|---|---|
| Habitants | 4 006 | 4 005 |
| Argent | 456 441 | 457 304 à 457 327 |
| Emplois | 8 123 à 8 127 | 8 220 |
| Bâtiments | 1 392 | 1 392 |
| Entreprises | 543 | 543 |

Cause attendue de la différence : sur ces 30 jours, la fin de janvier tombait au jour 30 avant, et tombe au jour 31 maintenant, donc en dehors de la fenêtre. De plus, chaque jour de janvier compte désormais pour 1/31 du mois.

## 5. Critères d'acceptation

- **Total mensuel des flux identique quelle que soit la longueur du mois : atteint.** Vérifié pour les 12 mois. Vérifié sur la part quotidienne lue par une étape de test placée juste après le budget, que budget, événements et entreprises utilisent aussi. Le montant d'argent n'a pas été comparé directement, mois par mois, avec un bilan constant.
- **Aucune échéance perdue ni doublée : atteint** (T-SAV-10, emprunt suivi sur deux fins de mois, fins de mois comptées sur 12 mois).
- **Date affichée correcte sur 12 mois : atteint** (366 jours, chaque jour contrôlé).
- **Tests existants verts : atteint** (§4.2).

Je n'ai pas fait de contre-épreuve sur l'ancien code : `test_i0103` appelle des fonctions qui n'existaient pas avant. Il ne peut donc pas démontrer qu'il aurait échoué.

## 6. Risques restants

- Une sauvegarde de la révision 17 relue après cette intervention garde son mois. En revanche, sa fin de mois peut arriver jusqu'à 2 jours plus tôt (mois de 28 jours) ou 1 jour plus tard (mois de 31 jours) qu'avec les mois de 30 jours. C'est la règle choisie dans `07_01` §8.
- L'année de vie de 3 jours n'a encore aucun effet : rien ne l'utilise avant L2.
- Le défaut de `run_days` (§4.1) est à traiter avant le rattrapage d'absence.
- La décision sur `citizens.gd:328` est en attente (§3).

## 7. Validation demandée

Valider I-01-03. Prochaine intervention prévue : I-01-04 (registre et identifiants stables), puis I-01-07 (générateurs aléatoires).
