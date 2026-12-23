# Lot L2 — Démographie : rapport de lot

Rédigé le 15 décembre 2026. Lot terminé, **validé le 15 déc. 2026 par le propriétaire** (« validation du lot 2 OK »). La validation a été donnée avant les derniers tests à lancer sur le PC du propriétaire : ils sont listés au §7.

## 1. Ce que le lot devait faire

D'après la feuille de route (09, §5), le lot L2 donne à la ville une vraie population. Chaque habitant a une date de naissance, un sexe et un statut. Les ménages sont comptés une seule fois, y compris les ménages pondérés. Les habitants naissent, vieillissent et meurent ; les ménages se forment et se séparent. Les arrivées et les départs se font ménage par ménage, avec un motif. Critère de fin du lot (§I-02-05) : chaque départ a une cause, le plafond des départs est respecté et INV-01 est vrai.

## 2. Les interventions

Toutes ont leur rapport dans `rapports/`, leur point de restauration `avant-…` et leur étiquette git.

1. **I-02-01 — Personnes datées** (validée le 13 déc., D-8 A, D-9 A).
   - Date de naissance, sexe, statut, blessure, début du chômage ; l'âge en découle.
   - Migration des sauvegardes (étape 4) ; générateur « personnes ».
2. **I-02-02 — Ménages pondérés et population unique** (validée le 13 déc., D-10 A à D-13 A).
   - La population est la somme des ménages (INV-01) ; fin des habitants « fantômes ».
   - `_residents` devient la demande d'installation ; groupes anonymes retirés ; migration étape 5.
3. **I-02-03 — Naissances, vieillissement, décès** (validée le 13 déc., D-14 A à D-22 A).
   - `demography.gd`, étape « démographie » de l'horloge ; table de mortalité de 05_01 ; décès liés aux incidents avec garde-fous et réglage.
4. **I-02-04 — Formation et séparation des ménages** (validée le 13 déc., D-23 A à D-32 A).
   - Départ du foyer, mise en couple, recomposition, séparation, partenaire venu d'ailleurs ; événements et tableaux dans Gestion.
5. **I-02-04b — Chargement déterministe** (validée le 13 déc., D-33 A à D-39 A).
   - Deux chargements du même fichier donnent la même suite (arbre en pause) ; jour de l'horloge relu au chargement.
6. **I-02-04c — Démographie en 4 tranches** (validée le 13 déc., D-40 A à D-44 A).
   - Une étape « relevé » puis 4 tranches : la plus longue étape de démographie en jeu passe de 7 ms à 2 ms.
7. **I-02-05 — Arrivées et départs par ménage** (validée le 15 déc., D-45 A à D-55 A).
   - 4 étapes « arrivées » : nombre du jour selon l'attractivité, 120 ménages au plus, jamais au-delà des logements libres.
   - Départs pour chômage de longue durée, plafonnés à 2 % des ménages par année de vie.
   - Retrait au hasard supprimé ; un événement « arrivee » ou « depart » par ménage, avec son motif ; évacuation avec cause.

## 3. Ce que le joueur voit changer depuis le lot L1

- **Population :** le nombre affiché est celui des habitants réels (somme des ménages). Une ancienne sauvegarde se convertit au chargement.
- **Vie des habitants :** naissances, vieillissement (une année de vie = 3 jours de jeu), décès ; des jeunes quittent le foyer, des couples se forment et se séparent.
- **Arrivées :** environ 100 ménages par jour dans une ville attractive qui a des logements libres ; elles ralentissent quand les logements se remplissent. Dans la ville d'essai de 9 072 logements, 99 % d'occupation au jour 51.
- **Départs :** toujours avec un motif (loyer trop cher, chômage de longue durée, séparation sans logement, enfants placés, expulsion). Plus de départ au hasard.
- **Journal et Gestion :** naissances, décès, ménages formés et séparés, arrivées et départs par motif.
- **Décès liés aux incidents :** réglage « Décès liés aux incidents », « Réduits » par défaut.

## 4. Conditions de livraison du lot (décision P8-D2, plan de tests §7)

**Dernière série complète** (`journaux_I-02-05/serie_finale/`, dans le projet, un test à la fois, après D-52 à D-54) :
- 27 tests sur 28 verts, dont i0101 10/10, i0102 15/15, i0103 15/15, i0104 17/17, i0105 22/22, i0106 23/23, i0107 9/9, i0108 35/35, i0109 20/20, i0110 8/8, i0111 25/25, i0201 24/24, i0202 19/19, i0204 30/30, i0204b 8/8, i0204c 15/15, i0205 30/30 ;
- tests de la révision 17 : `test_etat` RÉUSSI ; `test_run` et `test_compat` FIN ; `test_menages` 20/20 ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase3b` 26/26 ; `test_phase45` 29/29 ; `test_audit` sans verdict, `_end_of_day` d'un seul tenant 21,0 ms ;
- `test_i0203` : arrêté à T-DEM-01 dans la série, cause trouvée (D-55). Après D-55, relancé seul puis arrêté depuis l'application : 30 contrôles réussis, dont T-DEM-01 ; seul échec jusque-là T-DEM-13, connu ;
- T-INT-09 sans image : IDENTIQUES.

**Tests existants modifiés pendant le lot**, chaque fois avec l'accord du propriétaire : `test_menages` et 16 fichiers de tests (D-12, D-13), `test_i0201` (D-18), `test_i0102` (D-19, D-44, D-51), `test_i0203` (D-20, D-28, D-53, D-54, D-55), `test_i0204` (D-53), `test_i0111_fenetre` (option de vitesse, ×1 par défaut).

**Invariants :** INV-01 activé (I-02-02). Vérifié chaque jour dans `test_i0202` (100 jours), `test_i0203`, `test_i0204`, `test_i0205`.

**Contrôle du code :** 13 règles actives (C-05 et C-14 ajoutées pendant le lot), 0 échec à la dernière mesure (série de partie 2 d'I-02-05). Non relancé après D-52 à D-55, qui ne touchent que `events.gd` (une constante) et des tests.

**Garde-fou de croissance (I-02-05) :** 8 982 habitants au jour 51 à ×20, pour une borne basse de 7 710 (mesure de l'audit : 9 070 au jour 60) ; ×40 : 8 525 au jour 41.

**Registre :** chaque série est recopiée dans `08_PLAN_DE_TESTS.md` (§8).

## 5. Sauvegardes

Pas de vérification dédiée de fin de lot comme pour L1. Les sauvegardes sont couvertes par la série :
- `test_i0108` 35/35 : migrations des anciens formats, dont les étapes 4 (personnes datées) et 5 (ménages) ;
- `test_i0111` 25/25 : sauvegarde automatique, rechargement, argent identique ;
- `test_i0204b` 8/8 et T-INT-09 : chargement déterministe ;
- `test_i0205` : compteurs des départs pour chômage relus ; une sauvegarde plus ancienne se relit avec des zéros.

Le format reste 11 : les nouvelles données sont des clés facultatives (`demo`, suite du tableau « menages »).

## 6. Décisions prises pendant le lot

- I-02-01 : D-8 A (tirage des âges), D-9 A (statuts).
- I-02-02 : D-10 A à D-13 A (pilotage par la demande jusqu'à I-02-05, forme des ménages pondérés, adaptation des tests).
- I-02-03 : D-14 A à D-22 A (demande et solde naturel, enfants placés, décès liés aux incidents, coût gardé, règle §C.8).
- I-02-04 : D-23 A à D-32 A (couple, événements, logement, ménages pondérés, revenu du jeune ; interventions I-02-04b et I-02-04c décidées).
- I-02-04b : D-33 A à D-39 A. I-02-04c : D-40 A à D-44 A.
- I-02-05 : D-45 A à D-51 A (audit, réponse « Validez avec t recomandation »), D-52 A à D-54 A (« ● »), D-55 A.
- 15 déc. : vitesses ×10, ×20, ×40 seulement pour les essais, pas de bouton dans le jeu ; regroupement des tests ou tableau d'analyse : option C (rien ne change) ; menu des tests pour Windows (`MENU_TESTS.bat`).

## 7. Réserves et points ouverts à la fin du lot

**À lancer sur le PC du propriétaire** (menu `MENU_TESTS.bat`) :
- `test_i0203` en entier (attendu : seuls T-DEM-13 et T-DEM-09 en échec) ;
- `test_i0111_fenetre` avec fenêtre, et à ×1 sans affichage ;
- `test_input` (38/38 attendu) ;
- contrôle du code ;
- reprises du lot L1 : mesure de la fenêtre réduite, mesures de rendu, captures de `test_ui`.

**Échecs connus :**
- T-DEM-09 : natalité 4,6 à 5,7 ‰ sur 72 jours, pour 7 à 13 ‰ (D-30 A : jusqu'à I-09-02) ;
- T-DEM-13 : 19 à 28 ms par jour d'un seul tenant à 10 000 personnes, pour 2 ms (D-21 A). Depuis I-02-04c, chaque étape est contrôlée à 6 ms par `test_i0204c`.

**Défauts intermittents :**
- plantage `propagate_notification()` (signal 11) dans `test_input` et `test_i0111_fenetre`, avec et sans le code du lot ; recherche de la cause dans une intervention à part ;
- `test_phase3` (employeurs trop pleins) et `test_phase45` (accident) parfois en échec ; verts à la dernière série ;
- `test_i0204`, T-OBL-02 : un jeune ne trouve pas de logement une fois sur deux passages.

**Coûts :**
- étape « missions » à 40 à 50 ms (D-43 A, I-09-03) ;
- étape « arrivées 4/4 » jusqu'à 7,6 ms dans une ville de 9 000 habitants (statistiques refaites à cette étape).

**Tests devenus peu pertinents (proposés le 15 déc., à décider) :**
- `comparaison_30j`, `journal_30j`, `budget_62j` : comparaisons d'une seule intervention du lot L1 ;
- `test_i0202` partie 5 : la baisse de la demande ne provoque plus de départs ;
- seuil de T-DEM-13 d'un seul tenant ;
- `test_audit` : mesure d'un seul tenant de la journée.

**Reportés à un lot nommé :**
- départs pour chômage rattachés à un licenciement (I-03-02) ;
- droits au chômage en mois (I-05-04) ;
- départs pour insatisfaction et satisfaction calculée par l'horloge (I-07-01). D'ici là, les arrivées dépendent un peu du temps réel quand des images passent (D-53).

## 8. Archive de fin de lot (décision P9-D2 A)

À la validation : étiquettes `I-02-05` et `L2` sur le commit de ce rapport ; archive `CITE-L2.zip` tirée de l'étiquette `L2` (`git archive`), avec son empreinte SHA-256 notée dans `ETAT_CONTINUITE.md`.

Lot suivant : **L3 — Économie**, qui commence par l'audit d'I-03-01 (entreprises et postes par niveau), seulement sur demande.
