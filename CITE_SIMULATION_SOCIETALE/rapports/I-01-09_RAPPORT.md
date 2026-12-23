# I-01-09 — État des bâtiments : `hp` et `occ`, retrait de `bad`

Rédigé le 12 décembre 2026. **Intervention VALIDÉE le 12 déc. 2026** (« oui ») ; D-3 A ; D-4, D-5 et D-6 tranchés en A (§11) ; étiquette `I-01-09`.

Le présent rapport décrit :
- la série relancée après la validation de I-01-08 ;
- l'audit de I-01-09 ;
- l'étape 1, l'accesseur, faite sans changer le comportement ;
- un défaut de I-01-08 découvert en chemin, et son correctif ;
- la décision demandée.

## 1. État initial et points de restauration

- `avant-I-01-09` : posé sur le commit « I-01-08 validée » (3abc47f).
- `avant-correctif-I-01-08` : posé sur l'étape 1 (8c8c5dc), avant le correctif.

## 2. Série complète après l'adaptation des tests de I-01-08

Tests exécutés un à un (journaux : `journaux_I-01-09/serie_apres_I-01-08/`) :
- `test_socle` 15/15, `test_i0101` 10/10, `test_i0102` 15/15, `test_i0103` 15/15, `test_i0104` 17/17 ;
- `test_i0107` 9/9, `test_i0105` 22/22, `test_i0106` 23/23, `test_i0108` 35/35 ;
- `test_etat` vert (10 lignes OK, comme depuis I-01-01) ;
- `test_run` FIN, `test_compat` FIN ;
- `test_menages` 20/20, `test_phase2` 18/18, `test_phase3` 19/19, `test_phase3b` 26/26, `test_phase45` 29/29 ;
- `test_audit` : `_end_of_day` 18,7 ms, `_end_of_month` 3,8 ms ;
- T-INT-09 sans image : IDENTIQUES ;
- contrôle du code : 7 règles, 0 échec.

`test_input` a planté une fois, juste après « Échap ferme la pause ». Le message est le même qu'en I-01-02 et I-01-04 : `propagate_notification()` appelé depuis un autre fil, puis signal 11. C'est la 3e fois. Relancé seul : 38/38. Ce point reste ouvert.

## 3. Audit (lecture seule)

**Usages de `bad`.** On compte 36 usages dans 9 fichiers.
- Écrivains :
  - `city_life._degrade` : +1 par fin de mois où le moral est sous 0,25, et par faillite d'entreprise via `economy.bankrupt` ; à 3, façade sombre et expulsion des habitants (résidentiel) ; à 6, démolition ;
  - la remise à 0 dans `_month_update` quand le moral dépasse 0,4 ;
  - `dispatch.gd:404`, après un incendie tardif ;
  - la sauvegarde.
- Lecteurs : 22 tests `bad ≥ 3` ou `bad < 3`.

**Ce que prévoit le dossier** (`05_03` §C.2 et §C.4, feuille de route) :
- `_degrade` et la remise à 0 disparaissent ;
- abandon si le bâtiment est vide depuis plus de 6 jours avec `hp < 30` ;
- condamnation sous 10 points, démolition 6 jours plus tard.

L'usure d'un bâtiment vide (`WEAR_VACANT`) et l'entretien qui dépend des loyers sont rattachés à I-04-04, dans le lot L3.

**Mesures.**
- Ville de référence (emplacement 6) : aucun bâtiment n'a `bad > 0`, ni au départ ni après 30 jours ; aucun n'a `hp < 60`.
- Sauvegardes de référence : `bad` vaut 0 partout.
- Locaux d'entreprise : une faillite installe aussitôt un repreneur. Ils ne sont donc jamais vides aujourd'hui.

**Constat (décision D-3).** Retirer `_degrade` dès maintenant supprime la seule boucle de déclin du jeu, et rien ne la remplace avant L3. Aujourd'hui, l'état (`hp`) ne baisse qu'avec la criminalité (0,12 point par jour au plus), la maladie ou un incendie. Un bâtiment vide reste réparé chaque jour. L'abandon deviendrait donc presque impossible.

Même avec les valeurs prévues en L3, un bâtiment vide perdrait environ 0,17 point par jour, soit environ 400 jours pour passer sous 30. Ces valeurs sont des réglages [PI] à ajuster.

## 4. Étape 1 : accesseur `is_abandoned(b)` (sans changement de comportement)

**Modification.**
- `city_data.is_abandoned(b)` vaut vrai pour un bâtiment abandonné ou condamné. Il se calcule pour l'instant depuis `bad ≥ 3`.
- Les 22 lecteurs passent par cet accesseur : `citizens`, `city_build`, `city_life`, `dispatch`, `economy`, `fleet`, `game_ui`, `gestion`.
- Seuls les écrivains de `bad` et la sauvegarde y accèdent encore directement.

**Tests exécutés** (journaux : `journaux_I-01-09/accesseur/`) :
- journal 30 jours : identique à l'octet entre le code I-01-08 et le nouveau code ;
- budget 62 jours : identique à l'octet ;
- état complet après 30 jours (`compare_determinisme.py`) : IDENTIQUES ;
- `test_etat` vert ; contrôle du code : 0 échec ;
- `test_phase2` : 17/18. L'échec vient d'un défaut de I-01-08 (§5), pas de l'accesseur.

Commit 8c8c5dc.

## 5. Correctif d'un défaut de I-01-08 : employeur démoli juste avant la sauvegarde

**Constat.** Dans `test_phase2`, le rechargement a signalé « 231 personnes sur 3511 ont dû être réparées (7 %) ». Au-delà de 5 %, le chargement demande l'accord du joueur (P7-D4). Le test a donc vu un refus.

L'analyse du fichier montre que ces 231 personnes avaient un lieu de travail absent du fichier.

**Cause.**
- Quand un employeur est démoli, ses salariés gardent leur ancienne référence jusqu'au contrôle du jour suivant (`citizens._check_work`). C'est normal en cours de partie.
- Le format 10 écrivait −1 pour ces employeurs disparus : la table de correspondance ne les connaissait plus.
- Le format 11 écrivait l'identifiant tel quel. La réparation le comptait ensuite comme une personne réparée.

L'échec dépend de la ville que construit `test_phase2`, d'où la réussite pendant la série.

**Modification.** Dans `citizens.save_data`, un employeur absent de la ville s'écrit −1, comme au format 10. Aucun autre changement. Les incidents étaient déjà filtrés de la même façon (`dispatch.save_data`).

**Tests exécutés** (journaux : `journaux_I-01-09/correctif_I-01-08/`) :
- **Sonde** `sonde_employeur_demoli.gd`, hors des tests du projet, emplacement 4 nettoyé à la fin. Elle charge la ville de référence, démolit les 3 plus gros employeurs (379 personnes concernées), sauvegarde aussitôt, puis recharge.
  - Nouveau code : rechargement accepté sans question, aucune réparation.
  - Contre-épreuve sur le code d'avant le correctif : « 379 personnes sur 2931 ont dû être réparées (13 %) », chargement refusé.
- `test_i0108` 35/35 ; `test_phase2` 18/18, trois fois de suite ; `test_etat` vert ; `test_compat` FIN ; `test_i0104` 17/17 ; `test_menages` 20/20.
- T-INT-09 : deux processus IDENTIQUES ; identiques aussi à l'étape 1. Le correctif ne change rien quand aucun employeur n'a disparu.
- Contrôle du code : 0 échec.

**Test proposé, non ajouté.** Le scénario de la sonde pourrait devenir un contrôle de `test_i0108`. Je ne l'ai pas ajouté, car modifier un test demande votre accord.

## 6. Décision D-3 : le déclin des bâtiments jusqu'à I-04-04

| Option | Contenu | Conséquence |
|---|---|---|
| **A (recommandée)** | Je fais I-01-09 comme prévu : je retire `bad`, `_degrade` et la remise à 0, et j'applique la règle d'abandon du §C.2. J'ajoute à I-04-04 une note : abandon trop rare avec les valeurs prévues, à recaler. | Presque plus d'abandons spontanés jusqu'à L3. Une faillite n'abîme plus le bâtiment, et un repreneur s'installe. |
| B | Même chose, avec un relais provisoire retiré en I-04-04 : chaque mois de moral bas et chaque faillite enlève 25 points d'état ; un logement très abîmé dont les habitants sont mécontents se vide. | Le rythme actuel est à peu près gardé, mais avec une règle hors dossier, à valeurs inventées. |

Avec A comme avec B, voici ce que je ferai par défaut :
- un bâtiment non résidentiel reste « occupé » tant qu'une entreprise y est installée, ce qui est toujours le cas aujourd'hui ;
- un bâtiment abandonné le reste : le joueur peut le démolir.

## 7. Décisions du 12 décembre

« Validé : retirer le déclin sans relais, et correctif validé » : D-3 A, correctif de la sauvegarde validé. Point de restauration `avant-I-01-09-regles` (commit 790277a).

## 8. Modifications (commit efdc43e)

- **`city_data.gd`** : constantes `OCC_OCCUPIED` 0, `OCC_VACANT` 1, `OCC_ABANDONED` 2, `OCC_CONDEMNED` 3, `ABANDON_DAYS` 6 et `DEMOLISH_DAYS` 6 [PI], `HP_ABANDON` 30, `HP_CONDEMN` 10. `is_abandoned(b)` lit désormais `occ` (abandonné ou condamné).
- **`city_life.gd`** :
  - `set_occupancy(id, occ, cause)`, seul écrivain du statut. Il met à jour les dates (`vacant_since`, `condemned_on`). Pour un abandon ou une condamnation, il assombrit la façade, évacue les habitants d'un logement (`citizens.evict` : relogement ou départ) et publie un événement `abandon` (sans bandeau) ou `condamne` (avec bandeau).
  - `damage(id, amount, cause)` : entrée publique vers `_hurt`.
  - `_daily_occupancy()`, appelé à la fin de `_daily_wear` :
    - un logement résidentiel passe vacant quand plus personne n'y habite (personnes suivies et groupes, `home_count`) ;
    - il redevient occupé dès qu'on y habite ;
    - abandon si vacant depuis plus de 6 jours avec `hp < 30` ;
    - condamnation si `hp < 10` ;
    - démolition 6 jours après la condamnation.
    Les bâtiments en chantier ou en feu ne changent pas de statut ce jour-là. Un local d'entreprise reste occupé, car un repreneur arrive toujours.
  - Retirés : `_degrade` et la remise à 0 par le moral dans `_month_update`.
- **`dispatch.gd`** : un incendie maîtrisé tard enlève 20 points d'état (`FIRE_LATE_HP` [PI], l'équivalent d'un ancien cran dans la migration) au lieu d'ajouter un cran à `bad`.
- **`economy.gd`** : la faillite ne dégrade plus le bâtiment.
- **`events.gd`** : types `abandon` et `condamne`.
- **Sauvegarde, format 11 inchangé** :
  - écriture de `oc`, plus `vs` et `co` s'ils sont posés ; `bad` n'est plus écrit ;
  - au chargement, la façade d'un bâtiment abandonné ou condamné est assombrie (avant, elle reprenait sa couleur au rechargement).
- **`save_migrations.gd`** : étape 3 de la migration 10 → 11, `_occ_depuis_bad`, selon `05_03` §L :
  - `bad ≥ 6` → condamné ;
  - `bad ≥ 3` → abandonné si vide, sinon occupé avec `hp ≤ 30` ;
  - sinon occupé, ou vacant pour un logement sans personne suivie ;
  - `hp` absent → 100 − 20 × `bad`.
  La même conversion s'applique à un fichier de format 11 écrit avant I-01-09. Elle écrit une ligne au rapport de chargement.
- **Interface** : la fiche affiche « condamné : démolition dans N jours » ; Gestion affiche « abandonné » ou « condamné ».
- **`controle_code.py`** : règles C-02 (aucune écriture de `bad`) et C-03 (aucun appel de `_degrade`) activées, comme prévu dans l'outil pour I-01-09.
- **`09_FEUILLE_DE_ROUTE.md`, I-04-04** : note de recalage (abandon très rare avec les valeurs prévues).

## 9. Tests exécutés

- **`test_i0109` (nouveau) : 20/20**. Il couvre :
  - les règles de migration sur des données construites ;
  - un format 11 d'avant I-01-09 ;
  - T-LOG-13 : emplacement 3 de référence chargé, aucun `bad`, population et bâtiments inchangés ;
  - le critère d'acceptation sur la ville de référence, avec 25 anciens abandons posés, dont 3 habités : 22 bâtiments hors service au chargement et 22 au premier jour réellement joué. Les 3 logements habités restent occupés avec `hp ≤ 30`, comme le prévoit §L. L'égalité stricte vaut donc pour les anciens abandons vides ;
  - T-LOG-07, partie dynamique : vacant depuis 6 jours avec `hp` 25 → encore vacant ; depuis 7 jours → abandonné ; vacant avec `hp` 35 ou habité avec `hp` 25 → pas d'abandon ;
  - la condamnation et la démolition au 6e jour ;
  - `damage` et l'incendie tardif ;
  - la faillite et un moral très bas, sans dégradation ;
  - la sauvegarde des statuts, dates et `hp`.
- **Mise au point du test** (journaux `mise_au_point/`) :
  - trois choix de bâtiment à corriger, car après un jour d'usure presque aucun bâtiment n'est à 100 points ;
  - juste après un chargement, le premier pas de l'horloge ne joue pas le jour (`_last_day = -1`) : le test fait deux pas et vérifie que le jour a bien été joué.
- **Contre-épreuve** : abandon permis dès 6 jours (`>=` au lieu de `>`) → `test_i0109` 19/20, échec attendu ; code remis.
- **Série complète** (journaux `serie/`), un test à la fois :
  - socle 15/15, i0101 10/10, i0102 15/15, i0103 15/15, i0107 9/9, i0105 22/22, i0106 23/23, i0108 35/35, i0109 20/20 ;
  - `test_etat` vert, `test_run` et `test_compat` FIN, ménages 20/20, phase 3a 19/19, phase 3b 26/26, phases 4-5 29/29 ;
  - `test_audit` : `_end_of_day` 20,5 ms (18,7 ms avant), `_end_of_month` 4,0 ms ;
  - T-INT-09 IDENTIQUES ; `test_input` 38/38 ; contrôle du code : 9 règles, 0 échec.
  - **`test_i0104` 16/17** et **`test_phase2` arrêté** (lecture de `bad`) : voir §10.
- **Comparaison à court terme avec le code d'avant les règles** (`avant-I-01-09-regles`) : journal 30 jours et budget 62 jours identiques à l'octet.

## 10. Ce que la série a révélé, et les décisions demandées

**Effet de D-3 A sur une longue durée.** `test_i0104` fait vivre la ville de référence 360 jours sans joueur.
- Avec l'ancienne boucle, environ 550 bâtiments, soit 40 % de la ville, sont démolis. La population tombe à 2 958 personnes, et environ 1 000 personnes et 550 ménages disparaissent.
- Avec D-3 A, aucun bâtiment n'est démoli. La ville atteint 4 001 personnes et personne ne la quitte : les autres départs (loyer trop lourd, objectif de population en baisse) ne se déclenchent pas dans cette ville.

Ma mesure sur 30 jours (aucun `bad` posé) ne pouvait pas le montrer : il fallait trois mois de moral bas pour un abandon. **L'effet de D-3 A est donc bien plus fort que ce que j'avais laissé entendre.**

Le contrôle de `test_i0104` « des entités ont bien disparu » reposait sur ce déclin.

**D-4 : confirmer D-3 A ?** Les deux choix :
- **A (recommandé) : confirmer.** Le dossier prévoit le déclin par la vacance et l'entretien (I-04-04). L'ancienne boucle vidait 40 % d'une ville laissée seule en un an, ce qui paraît excessif.
- **B : passer à l'option B de D-3** : relais provisoire par les points d'état, valeurs à régler.

**D-5 : `test_i0104`.** Deux choix :
- **A (recommandé)** : le test démolit lui-même un immeuble habité par mois pendant les 360 jours, avec un commentaire « Décision D-3 A ». Copie lancée hors du projet : 17/17, avec 13 bâtiments, 4 personnes et 2 ménages disparus (les ménages évacués sont surtout relogés). Proposition : `proposition_test_i0104/test_i0104.diff`.
- **B** : retirer ce contrôle.

**D-6 : `test_phase2`.** Changements proposés, commentés « Décision D-3 A du 12 déc. 2026 » :
- `int(b.bad) < 3` et `int(b.bad) == 0` deviennent `not g.is_abandoned(b)`, aux lignes 95, 109, 206, 212 et 252 ;
- le contrôle de la faillite vérifie l'événement, l'article et le repreneur, et que le bâtiment n'est ni abîmé ni abandonné (au lieu de `bad == 1`).

Copie lancée hors du projet : 18/18. Proposition : `proposition_test_phase2/test_phase2.diff`.

Toujours proposé, non ajouté : le scénario de la sonde « employeur démoli » dans `test_i0108` (§5).

## 11. Décisions D-4 à D-6 et tests adaptés

« Comme recommandé » : D-4 A (option A de D-3 confirmée), D-5 A, D-6 A. Point de restauration `avant-I-01-09-tests`.

- `test_i0104` : chaque mois, pendant les 360 jours, le test démolit lui-même un immeuble habité. Commentaire « Décision D-3 A du 12 déc. 2026 ».
- `test_phase2` : `bad` est remplacé par `g.is_abandoned(b)`. Le contrôle de la faillite vérifie l'événement, l'article et le repreneur, et que le bâtiment n'est ni abîmé ni abandonné. Chaque ligne changée porte le commentaire « Décision D-3 A du 12 déc. 2026 ».
- Les changements sont exactement ceux des propositions (`journaux_I-01-09/tests_adaptes/tests_adaptes.diff`).

Tests exécutés dans le projet : `test_phase2` 18/18, `test_i0104` 17/17, contrôle du code 9 règles, 0 échec. Avec la série du §9, tous les tests sont verts.

Points qui restent ouverts :
- le plantage intermittent de `test_input` ;
- le recalage de l'abandon en I-04-04 ;
- le scénario « employeur démoli » proposé pour `test_i0108` (non ajouté).
