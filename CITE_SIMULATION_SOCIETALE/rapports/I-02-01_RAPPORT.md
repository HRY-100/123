# I-02-01 — Personnes datées (lot L2, démographie)

Rédigé les 12 et 13 décembre 2026. Intervention faite, **validée le 13 déc. 2026 par le propriétaire** (« Validé, lance I-02-02 »).

## 1. État initial et point de restauration

- Lot L1 validé le 12 déc. (« Validé, fais l'archive L1 »), étiquettes `I-01-11` et `L1`, archive `CITE-L1.zip`.
- Lancement : « ok lance I-02-01 ».
- Point de restauration : `avant-I-02-01`, sur le commit c612689.

## 2. Audit (lecture seule)

**Ce que demande la feuille de route (09 §5).** Chaque personne a `birth` (jour de naissance), `sex`, `status`, `hurt_until`, `unemp_since` et `leave_fail`. L'âge en 3 tranches (`_age` : enfant, actif, senior) devient une donnée dérivée. Une année de vie dure 3 jours de jeu (`DEMO_YEAR_DAYS`). Les sauvegardes existantes sont complétées par l'étape 4 de la migration (07_01 §7.3). Tests : T-DEM-03, T-DEM-06, T-DEM-12.

**Le code aujourd'hui.**
- Les personnes sont les agents de `citizens.gd` (10 000 au plus) : tableaux `_pid`, `_home`, `_age`, `_job`, `_hh`, `_work`… Au-delà, les habitants sont des groupes anonymes, sans personnes (leur remplacement relève de I-02-02).
- Les agents naissent à deux endroits seulement : l'arrivée d'un ménage (`_add_household`, `citizens.gd:238`) et le chargement (`load_data`, `citizens.gd:1141`). Ils disparaissent par `_remove_agent` (`citizens.gd:466`), qui échange avec le dernier.
- La composition d'un ménage est tirée à l'arrivée (`households.pick_comp`) : nombre d'actifs, d'enfants et de seniors, selon 6 profils (dont « Étudiant » et « Retraité »).
- `_age` est lu à 9 endroits : déménagement (`citizens.gd:315`), retrait (472), recherche d'emploi (612), emploi du temps (676, 713), attribution d'un lieu (834), voiture (923), contrôle des emplois (1064), revenus des ménages (`households.gd:207`). Aucun lecteur n'a besoin de changer.
- Sauvegarde : section `people` du format 11, avec `pid`, `home`, `age`, `job`, `start`, `hh`, `work` et les ménages. La réparation au chargement (`save_migrations._repair_people`) réécrit ces tableaux un à un : elle devra porter les nouveaux champs.

**Mesures sur les sauvegardes de référence (format 10).**
- `ville_8` : 4 217 personnes (1 195 enfants, 2 580 actifs, 442 seniors), 1 837 ménages.
- `ville_6` : 2 931 personnes (797, 1 811, 323), 1 313 ménages ; 4 001 habitants affichés, dont environ 1 070 en groupes anonymes.
- `ville_3` : 1 personne (un retraité seul) ; c'est l'emplacement 3 de `test_compat`.

**Trois constats qui orientent la réalisation.**

1. **Pas de vieillissement avant I-02-03.** Il n'y a encore ni décès ni naissance. Si l'âge était recalculé chaque jour depuis la date de naissance, les enfants deviendraient adultes en 54 jours et les adultes retraités en 138 jours, sans personne pour les remplacer : la ville perdrait ses actifs. La feuille de route prévoit cette parade (« `_age` maintenu comme cache dérivé pendant la transition »). Donc, dans I-02-01 :
   - la date de naissance est tirée et conservée ;
   - `_age` et `status` restent ceux fixés à l'arrivée ;
   - la fonction de passage d'âge (05_01 §C.5) est écrite et testée (T-DEM-03), mais le jeu ne l'appelle pas encore. I-02-03 l'appellera, en même temps que les décès et les naissances.
2. **Format inchangé.** Les sauvegardes au format 11 écrites depuis I-01-08 n'ont pas ces champs. Comme pour l'état des bâtiments en I-01-09, elles sont complétées au chargement par la même étape que la migration 10 → 11. Pas de format 12.
3. **Tirages à part.** Les dates de naissance et les sexes sont tirés avec un générateur à eux, nommé « personnes » dans le registre. Les générateurs existants (démographie, emploi, mobilité) gardent exactement leurs suites : le jeu se comporte comme avant, et les tests à graine fixe ne bougent pas.

**Ce qui manque à la conception.** 05_01 (§L) et 07_01 (§7.3) disent de tirer l'âge « selon une pyramide de référence ». Cette pyramide n'est définie dans aucun document. C'est la décision D-8.

## 3. Décisions

Prises par vous le 13 déc. (« oui vasy ») :
- **D-8 A :** âges tirés par règles de ménage, sans donnée extérieure [PI] :
  - actif de 18 à 63 ans ; profil « Étudiant » de 18 à 25 ans ;
  - senior de 64 à 90 ans ;
  - couple : 5 ans d'écart au plus ;
  - enfant : de 0 à 17 ans, de 18 à 45 ans plus jeune que son parent le plus jeune.
- **D-9 A :** pas encore de statuts « étudiant » ni « inactif » ; ils viendront avec le marché du travail (05_02).
- **Pas de vieillissement en jeu avant I-02-03** : confirmé.

Rappel des décisions du 9 déc. (P5.1-D3) : sexe tiré à 50 % ; 3 % de couples de même sexe, moitié femmes, moitié hommes.

## 4. Réalisation

Commit a9d93e3. Fichiers : `bench/citizens.gd`, `bench/save_migrations.gd`, `outils/tests/test_i0201.gd` (nouveau), `outils/tests/controle_code.py` (règle C-13).

**Personnes (`citizens.gd`).**
- Six nouveaux tableaux, tenus comme les autres (agrandis à la création, échangés avec le dernier au retrait) :
  - `_birth` : jour de naissance, négatif pour une personne née avant le début de la partie ;
  - `_sex` : 0 femme, 1 homme ;
  - `_status` : 7 valeurs prévues par 05_01 §D, de « petite enfance » à « retraité » ;
  - `_hurt` : fin de blessure grave, −1 ;
  - `_unemp` : jour d'entrée au chômage, −1 ;
  - `_lfail` : échecs de départ du foyer.
- Constantes en tête du fichier, marquées [PI] : `DEMO_YEAR_DAYS` = 3, `RETIRE_AGE` = 64, bornes d'âge de D-8 A, `SAME_SEX_SHARE` = 0,03.
- **Arrivée d'un ménage** (`_add_household`) : âges et sexes tirés par `draw_people`, une fonction qui ne dépend que de son générateur. Le statut se déduit de la tranche et de l'âge.
- **Emploi** (`_set_job`) : trouver ou perdre un emploi fait passer l'actif d'« occupé » à « chômeur » ou l'inverse, et note le jour d'entrée au chômage.
- **Passage d'âge** (`passage`, 05_01 §C.5) :
  - à 3 ans, la petite enfance devient « élève » ; à 18 ans, l'élève devient chômeur, tranche « actif », et son école est libérée ; à 64 ans, l'actif devient retraité, tranche « senior », et son poste est libéré ;
  - les compteurs d'actifs et d'emplois suivent ;
  - **le jeu ne l'appelle pas encore** : I-02-03 l'appellera, avec les décès et les naissances.
- **Tranche d'âge** (`_age`, 3 valeurs) : elle reste lue par les 9 lecteurs existants, sans changement. Elle n'est plus écrite qu'à la création, à l'échange lors d'un retrait et au passage d'âge. La nouvelle règle C-13 du contrôle du code le vérifie.
- **Générateur « personnes »**, à part dans le registre : les générateurs existants gardent leurs suites.
- **Sauvegarde :** six nouvelles clés dans `people` (`birth`, `sex`, `status`, `hurt`, `unemp`, `lfail`). Au chargement, des tableaux de taille fausse font refuser les habitants, qui sont alors recréés d'après la population, comme avant.

**Migration et réparation (`save_migrations.gd`).**
- **Étape 4 de la migration 10 → 11** (`_personnes_datees`) :
  - âges tirés ménage par ménage, dans la tranche de l'ancien `age`, avec la même fonction `draw_people` que les arrivées ;
  - générateur semé par la graine de la carte et le numéro de l'étape, donc migration reproductible ;
  - statut d'après `age` et `job` ;
  - un chômeur est entré au chômage le jour du chargement.
- **Format 11 d'avant I-02-01** : même étape, appliquée au chargement, comme l'état des bâtiments en I-01-09. Le format reste 11.
- **Réparation au chargement :**
  - elle porte les six nouveaux tableaux ;
  - un statut ou un sexe hors des valeurs connues, d'une autre tranche que `age`, ou contraire à l'emploi, est recalculé et compté ;
  - des tableaux de taille fausse font recréer les habitants d'après la population, comme pour les autres tableaux.

## 5. Tests

**Proposés par la feuille de route :** T-DEM-03, T-DEM-06, T-DEM-12. **Tous exécutés**, dans `test_i0201`, avec d'autres contrôles.

**`test_i0201` : 24/24, au premier passage comme dans la série** (`journaux_I-02-01/`) :
- **Règles de tirage (D-8 A)**, sur 6 000 ménages de tous les profils, soit 12 832 personnes et 3 166 couples :
  - 0 âge hors tranche, 0 adulte « Étudiant » hors de 18 à 25 ans ;
  - 0 couple à plus de 5 ans d'écart, 0 écart parent-enfant hors de 18 à 45 ans ;
  - 2,65 % de couples de même sexe, 50,1 % de femmes ;
  - même graine, même résultat.
- **T-DEM-12 (migration 10 → 11 de `ville_8`, 4 217 personnes)** :
  - tranche dérivée identique à l'ancien `age`, personne par personne : 0 différence ;
  - âges dans les tranches au jour du chargement, statuts cohérents ;
  - chômeurs entrés au chômage ce jour-là ; emplois inchangés (2 578) ;
  - second chargement : mêmes dates et mêmes sexes.
- **Format 11 sans dates :** complété au chargement, avec les mêmes dates que la migration 10 → 11.
- **Réparation :** un retraité ayant un emploi redevient « actif occupé », et le rapport le signale.
- **Pas de vieillissement en jeu :** 8 jours de jeu, soit plus de 2 années de vie. Dates, tranches et statuts des 4 217 personnes sont inchangés, sauf le passage occupé ↔ chômeur.
- **Arrivées :** 102 personnes ajoutées, toutes avec une date dans leur tranche et un statut cohérent.
- **T-DEM-06 :** sauvegarde puis rechargement de 4 319 personnes. Identiques : pid, naissance, sexe, statut, blessure, chômage, échecs de départ, ménage (hid) et logement. Le générateur « personnes » est sauvegardé.
- **T-DEM-03 :** à 18 ans, statut « chômeur », tranche « actif », école libérée, un actif de plus. Vérifiés aussi : le passage à 3 ans (petite enfance → élève) et la retraite à 64 ans (poste libéré, un actif et un emploi de moins).

**Contre-épreuve** (3 défauts volontaires, code remis ensuite et vérifié identique) → 3 échecs, chacun au bon endroit :
- âges tirés dans la mauvaise tranche : « âges dans les tranches » échoue (1 529 personnes hors tranche) ;
- blessure non sauvegardée : T-DEM-06 échoue ;
- poste gardé à la retraite : le contrôle « retraite » échoue.

**Règle C-13 :** une écriture interdite de `_age`, ajoutée dans une copie de `households.gd`, est repérée. Fichier remis.

**Le jeu se comporte exactement comme avant** (`journaux_I-02-01/comportement/`). Même partie de 30 jours (`determinisme_30j`, emplacement 6), avec le code d'avant I-02-01 et le nouveau. Une fois retirés ce que l'ancien code ne peut pas écrire (les 6 nouveaux champs, l'état du générateur « personnes », l'empreinte et la date de la sauvegarde), les deux états sont **identiques** : même argent au centime (457 499,58), 2 937 personnes et 1 313 ménages des deux côtés.

**Série complète** (journaux : `journaux_I-02-01/serie/`, un test à la fois) :
- socle 15/15, i0101 10/10, i0102 15/15, i0103 15/15, i0104 17/17, i0107 9/9 ;
- i0105 22/22, i0106 23/23, i0108 35/35, i0109 20/20, i0110 8/8, i0111 25/25, **i0201 24/24** ;
- `test_etat` RÉUSSI, `test_run` et `test_compat` FIN ;
- ménages 20/20, phase 2 18/18, phase 3 19/19, phase 3b 26/26, phases 4-5 29/29 ;
- `test_audit` : `_end_of_day` 19,9 ms, `_end_of_month` 3,4 ms (20,0 et 3,3 en I-01-11) ;
- T-INT-09 : IDENTIQUES ; les dates de naissance sont donc reproductibles d'une partie à l'autre ;
- `test_i0111_fenetre` : 9/9 sans affichage, 7/7 sous écran virtuel ;
- contrôle du code : 11 règles, 0 échec.

**`test_input` : n'a pas pu aller au bout, ni avec le nouveau code, ni avec l'ancien.**
- Nouveau code : 3 plantages sur 3. Un au démarrage (dans la série), puis deux en Flânerie, après 36 contrôles réussis.
- Ancien code (étiquette `avant-I-02-01`), mêmes conditions : 2 plantages sur 2, un au démarrage et un juste avant la Flânerie, après 35 contrôles.
- Le message est toujours le même : `propagate_notification()` appelé depuis un autre fil, puis signal 11. C'est le défaut connu, apparu avant L2. I-02-01 n'y est pour rien. Mais il est devenu bien plus fréquent ce jour-là : `test_input` avait fait 38/38 du premier coup en I-01-11.
- Les 36 contrôles qui passent avant le plantage (clavier, souris, outils, fiches, Gestion, pause) sont tous réussis.

## 6. Critères d'acceptation

- **Tranches dérivées identiques à l'ancien `_age` après migration : atteint** (0 différence sur 4 217 personnes).
- **Sauvegarde et rechargement exacts : atteint** (T-DEM-06, 0 différence sur 4 319 personnes).
- **Anciennes sauvegardes chargeables : atteint** (formats 10 et 11 d'avant I-02-01 ; `test_i0108`, `test_compat`).
- **Pas de régression : atteint** pour toute la série, sauf `test_input`, bloqué par le plantage connu (§5).

## 7. Points ouverts

- **Plantage `propagate_notification()`** : 10 occurrences en tout, dont 5 ce jour-là, avec l'ancien code comme avec le nouveau. Il empêche maintenant `test_input` d'aller au bout. Je propose d'en chercher la cause dans une intervention à part. C'est à vous de décider quand.
- **Pyramide des âges.** Les âges suivent les règles de D-8 A, pas une vraie pyramide. Si vous me fournissez la pyramide française de l'INSEE, la fonction de tirage pourra l'utiliser sans autre changement.
- **Statuts « étudiant » et « inactif »** (D-9 A) : à faire avec le marché du travail (05_02).
- **Le passage d'âge** est prêt mais pas appelé : I-02-03.
