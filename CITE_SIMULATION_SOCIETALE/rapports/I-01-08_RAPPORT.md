# Rapport d'intervention I-01-08 — Sauvegarde au format 11

Date : 12 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

Lancée après la validation de `test_phase45` par le propriétaire (« Validé, lance I-01-08 I-01-09 I-01-10 I-01-11 »). Les quatre interventions sont enchaînées, avec un arrêt dès qu'une décision revient au propriétaire.

## 1. État initial et point de restauration

- Départ : commit f3dfd53 (`test_phase45` corrigé, étiquette `phase45-valide`), copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-08`. Retour arrière : `git checkout avant-I-01-08 -- bench/ outils/tests/`, puis supprimer `bench/save_migrations.gd`, `outils/tests/test_i0108.gd` et le dossier `outils/tests/sauvegardes_v10/`.
- **Attention au retour arrière** : une sauvegarde écrite au format 11 n'est pas lisible par le code d'avant (sens unique, décision P4-D2). Le fichier `ville_N.v10.json` créé à la première sauvegarde v11 permet de retrouver la ville au format 10.
- Avant toute exécution du nouveau code, j'ai copié les 4 sauvegardes de format 10 de la machine de travail (emplacements 3, 6, 7 et 8) dans `outils/tests/sauvegardes_v10/`. Elles servent de référence fixe aux tests ; les tests existants réécrivent sinon ces emplacements à chaque série.

## 2. Ce que faisait le code d'avant

- `_save` écrivait directement le fichier final (A8) : un arrêt pendant l'écriture pouvait laisser un fichier coupé, et donc perdre la ville.
- `_load` complétait les anciens formats clé par clé, avec des valeurs par défaut dispersées sur 150 lignes.
- Les identifiants des bâtiments, des personnes et des ménages étaient renumérotés à chaque chargement ; les références passaient par le rang dans la liste.
- Une seule référence incohérente dans les habitants faisait recréer **toute** la population (`citizens.load_data`, « tout ou rien »).
- L'écran des emplacements analysait chaque fichier en entier (454 Ko pour `ville_8.json`) pour afficher un nom et une date.
- Rien n'était sauvegardé de l'horloge (hors temps et mois), des compteurs d'identifiants, des générateurs aléatoires, du grand livre (mois en cours, historique) ni du bus d'événements.

## 3. Ce qui change

1. **`bench/save_migrations.gd` (nouveau)** :
   - une fonction par saut de version, `_migrate_v1_to_v2` à `_migrate_v10_to_v11`, appliquées dans l'ordre sur une **copie** du dictionnaire lu, avant d'effacer la ville en cours ;
   - les valeurs par défaut des versions 1 à 10 (`07_01` §7.2) y sont regroupées sans changer leur effet : carte « plaine » et graine 1234 ; densité « Ville » ; habitants recréés d'après la population sous la version 6 ; grilles de sens uniques et de ronds-points vides ; délai de grâce des réseaux. Les sauts 2 → 3, 3 → 4, 6 → 7 et 7 → 8 n'écrivent rien (la révision 17 n'avait rien à compléter, ou le jeu complète au fil de la partie) ;
   - deux règles valables pour tous les formats restent au chargement : services absents du budget à 100 %, logements considérés comme pleins si `residents` manque ;
   - migration 10 → 11, étapes 1, 2, 12 (en partie), 13 et 14 de `07_01` §7.3 :
     - identifiants : `bid` dans l'ordre de la liste, `pid` et `hid` dans l'ordre des tableaux, compteurs du registre = maximum + 1 ; les références par rang deviennent des identifiants. C'est exactement la numérotation que faisait le chargement d'avant ;
     - temps : section `clock` (temps, jour, mois, début du mois) ; sans début de mois enregistré, le calendrier réel est placé comme `_migrate_calendar` (I-01-03) ;
     - grand livre ouvert avec le solde, sans historique ; bus vide ;
     - générateurs : aucun état écrit, ils sont dérivés de la graine de la partie au chargement, comme avant ;
     - contrôles : population, personnes, bâtiments, solde et incidents ouverts comparés avant et après ; tout écart est écrit dans le rapport ;
   - fonctions pures : même fichier, même résultat, aucun tirage aléatoire ;
   - **réparation référence par référence** (`repair`, `07_01` §4.2), qui remplace le « tout ou rien » :
     - lieu de travail introuvable → −1, la personne reste (chômage) ;
     - logement d'une personne différent de celui de son ménage → aligné ;
     - ménage dont le logement est introuvable → retiré avec ses membres (l'état « Hébergé » arrive avec le lot L3) ;
     - ménage déjà complet, ménage introuvable → personne retirée ;
     - identifiant invalide ou en double → nouvel identifiant ; compteurs relevés si besoin ;
     - incident dont le bâtiment est introuvable → retiré ;
     - tableaux de tailles incohérentes → habitants recréés d'après la population, comme avant (rien à réparer une à une).
2. **Format 11** (`game_scene.gd`, `citizens.gd`, `households.gd`, `dispatch.gd`, `events.gd`) :
   - bloc `meta` écrit **en tête** du fichier : format, nom, carte, population, date de jeu, `saved_unix` (temps universel), `saved_local`, `echelle_euros`, empreinte SHA-256 du reste du fichier ;
   - nouvelles sections : `clock`, `registry` (compteurs et états des générateurs en texte), `ledger` (mois en cours, historique), `bus` (prochain identifiant, file du lendemain) ;
   - chaque bâtiment porte son `bid`, chaque personne son `pid`, chaque ménage son `hid` ; les références sont des identifiants, gardés tels quels au chargement ;
   - couleurs des bâtiments en hexadécimal (`"cccccc"`, 50 octets de moins par bâtiment) ;
   - `version` vaut 11 : le code d'avant refuse proprement le fichier (« version plus récente du jeu ») au lieu de le lire de travers ;
   - **disposition** : les clés de premier niveau du format 10 restent à leur place ; seules `time`, `month`, `month_start` (passées dans `clock`) et `date` (passée dans `meta`) disparaissent. Les familles du §6.1 qui n'ont pas encore de données (économie, institutions, environnement, social, gouvernance) seront créées par les lots qui les apportent. Voir la décision D-2 (§5).
3. **Écriture atomique** (`_write_save`, `07_01` §6.2) :
   1. texte prêt ; 2. `ville_N.json.tmp` écrit et fermé ; 3. `.tmp` relu : analyse, format 11, empreinte, nombre de bâtiments et de personnes ; 4. ancien fichier renommé en `.bak` (le `.bak` précédent est remplacé) ; 5. `.tmp` renommé ; 6. vignette en dernier ;
   - un échec à l'une des étapes laisse l'emplacement d'origine intact, avec un message ;
   - au démarrage, les `.tmp` orphelins sont supprimés ; si le fichier principal manque, sa copie `.bak` est chargée (et le rapport le dit) ;
   - **P7-D1** : à la première sauvegarde v11 dans un emplacement qui contenait un ancien format, celui-ci est copié en `ville_N.v10.json`. Une copie existante n'est jamais remplacée (nom suivant : `ville_N.v10.2.json`) ni supprimée, même quand le joueur supprime l'emplacement ; le `.bak`, lui, part avec l'emplacement (S12).
4. **Chargement** :
   - ordre : lecture, contrôle d'avant (`_save_problem`, qui lit désormais les deux formes), migration, contrôle du format 11, réparation, puis seulement effacement de la ville en cours ;
   - **P7-D4 et S9** : si plus de 5 % des personnes ont dû être réparées, ou si l'empreinte ne correspond pas (fichier modifié hors du jeu), rien n'est chargé sans l'accord du joueur. L'écran des emplacements affiche alors une confirmation (« Charger quand même ») ; la ville en cours n'a pas été touchée ;
   - **rapport de chargement** : lignes de migration et de réparation, écrites dans la console et gardées dans `_load_report` ; les réparations sont aussi inscrites au journal de la ville, et le bandeau le signale (« 3 réparation(s), voir le journal »). Les lignes de simple conversion (format 10 → 11) ne vont pas au journal : elles n'appellent aucune action du joueur, et le journal de la partie reste ainsi identique à celui d'avant ;
   - les états des générateurs (format 11) sont remis **à la fin** du chargement, après les calculs qu'il fait : le hasard reprend exactement où il en était à la sauvegarde (P7-D3) ;
   - **satisfaction des bâtiments** : celle du fichier est remise après les calculs du chargement. Recalculée au chargement, elle reprenait des valeurs de la partie d'avant (population, trajets, stationnement), constat de I-01-07 (§4.3). Le calcul normal la reprend ensuite.
5. **Écran des emplacements** (`game_ui.gd`, `_slot_meta`) :
   - format 11 : seuls les 4 premiers Ko sont lus (bloc `meta`) ; formats 1 à 10 : lecture complète, comme avant ;
   - confirmation avant un chargement signalé (P7-D4, S9) ; suppression d'un emplacement : `.bak` et `.tmp` compris.
6. **Ville sans agents** : les tableaux vides sont écrits `""` sans appel à `Marshalls` (A11), y compris les nouveaux (`pid`, `hh_hid`).

### Ce qui n'a pas été fait (hors périmètre de I-01-08)

- Étapes 3 à 11 et le reste de l'étape 12 de la migration (`bad` → `occ`, personnes datées, ménages pondérés, entreprises…) : chacune viendra avec son lot (décision P9-D1).
- Rattrapage d'absence (`saved_unix` est écrit, rien ne le lit encore : I-09-01).
- Sauvegarde automatique : I-01-11.

## 4. Tests réellement exécutés

Journaux : `rapports/journaux_I-01-08/`. Tests lancés un par un.

### 4.1 `test_i0108` (nouveau) : **35 réussis, 0 échec**

Sauvegardes de référence : les 4 fichiers de format 10 copiés dans `outils/tests/sauvegardes_v10/`. Emplacements 4 et 5, hors des 3 emplacements du joueur, nettoyés à la fin.

- **Démarrage** : un `.tmp` orphelin posé avant le lancement du jeu est supprimé.
- **`ville_7.json`** : c'est le fichier qu'abîme volontairement `test_etat` (un bâtiment sans hauteur). Il est refusé avant d'effacer la ville en cours, comme avec le code d'avant.
- **T-SAV-04** (`ville_3`, `ville_6`, `ville_8`) : chargés ; bâtiments, personnes, solde au centime et incidents ouverts identiques au fichier ; identifiants 1 à n ; aucun écart dans le rapport ; fichier d'origine jamais réécrit (empreinte inchangée).
- **T-SAV-06** : deux migrations du même fichier donnent le même dictionnaire, octet pour octet (469 Ko) ; le dictionnaire lu n'est pas modifié.
- **T-SAV-01** : sauvegarde, rechargement, sauvegarde de la ville de référence (1 388 bâtiments) : contenu identique hors `meta`, mêmes identifiants et compteurs.
  - Premier passage : 1 échec. La satisfaction de 1 051 bâtiments changeait au rechargement (constat déjà fait en I-01-07). Corrigé dans le code (§3, point 4), pas dans le test.
- **Format** : `meta` en tête (266 octets), version 11, sections `clock`, `registry`, `ledger`, `bus`, plus de `time` ni de `date` à plat, couleurs en hexadécimal.
- **T-SAV-02** : arrêt simulé après chacune des 5 étapes, puis redémarrage simulé : l'emplacement se charge toujours, sans perte. Étapes 1 à 3 : l'ancien fichier ; étape 4 : sa copie `.bak` ; étape 5 : le nouveau. Le `.tmp` laissé est supprimé au redémarrage.
- **T-SAV-03** : disque plein simulé (`.tmp` écrit à moitié) : échec signalé, emplacement d'origine identique à l'octet, aucun `.tmp` laissé. C'est une simulation : un vrai disque plein n'a pas été essayé.
- **S9** : fichier modifié à la main : le chargement attend l'accord du joueur, ville en cours intacte.
- **T-SAV-07** : 10 lieux de travail rendus invalides → « 10 personne(s) sans emploi après chargement : lieu de travail introuvable », 4 217 personnes avant et après ; la ligne figure au journal de la ville.
- **P7-D4** : un ménage sur cinq sans logement valide (857 personnes, 20 %) : accord demandé, ville en cours intacte ; avec l'accord, la ville se charge (3 360 personnes).
- **T-SAV-05** : formats 9, 8, 6, 5 et 1 chargés. Ces fichiers ont été **fabriqués** en retirant d'une sauvegarde de format 10 les champs que ces formats n'avaient pas ; ils n'ont pas été produits par les anciennes révisions du jeu, que le dépôt ne contient pas. Résultats : délai de grâce posé ; grilles de sens uniques vides ; habitants gardés au format 6 ; densité « Ville » et habitants recréés au fil du jeu aux formats 5 et 1 ; carte « plaine » et graine 1234 au format 1.
- **T-SAV-12** : première sauvegarde v11 dans un emplacement de format 10 : `ville_4.v10.json` identique à l'original ; une deuxième sauvegarde ne crée pas de seconde copie.
- **T-SAV-13** : format 11 lu par `meta` seul en 0,06 ms ; une sauvegarde de format 10 de 454 Ko demande toujours une lecture complète (11,5 ms) et reste affichée.
- **T-SAV-14** : ville sans agents sauvegardée et relue. Entre les deux repères du journal, les seules lignes d'erreur viennent du rendu sans écran (vignette, herbe), déjà présentes avant ; aucune erreur `raw_to_base64` (A11).

### 4.2 Même partie avec l'ancien et le nouveau code

Sur la sauvegarde de référence `ville_6.json` (format 10), ancien code (`avant-I-01-08`, copie séparée) et nouveau code :
- journal de la ville sur 30 jours (`journal_30j`) : **identique à l'octet** ;
- budget jour par jour sur 62 jours (`budget_62j`) : **identique à l'octet** ;
- même comparaison après un passage par le format 11 (chargement du fichier v10, sauvegarde en v11, nouveau chargement) : **identique à l'octet**, pour les deux.

La migration, le nouveau chargement et la remise de la satisfaction ne changent donc pas le cours de la partie sur ces 62 jours.

### 4.3 Série complète (tests lancés un par un)

- `test_socle` 15/15 ; `test_i0101` 10/10 ; `test_i0102` 15/15 ; `test_i0107` 9/9 ; `test_i0106` 23/23 ; `test_i0108` 35/35 ;
- `test_etat` : tout réussi ; `test_run` « TEST FIN » ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase3b` 26/26 ;
- `test_input` (écran virtuel 1920 × 1080) : 38/38 ;
- `test_audit` : `_end_of_day` 18,1 ms (19,3 en I-01-06), `_end_of_month` 3,6 ms (4,2) ;
- **5 tests ou outils échouent, tous parce qu'ils vérifient le format 10 lui-même** (détail au §5) : `test_i0103` 10/15, `test_i0104` 16/17, `test_i0105` 21/22, `test_phase45` 28/29, et la comparaison de déterminisme T-INT-09 ;
- T-INT-09 (deux processus, même sauvegarde, 30 jours sans image) : l'outil répond « différents » sur la seule clé `meta`. Hors `meta`, départ et fin sont identiques ; dans `meta`, seules la date et l'heure de sauvegarde diffèrent, et l'empreinte est la même (`determinisme_compare_sans_meta.log`) ;
- contrôle du code : 1 échec au premier passage, règle C-10. Mon module de migrations utilisait le mois de 30 jours du jeu (`DAYS_PER_MONTH`) à un endroit que la règle ne liste pas. Je n'ai pas modifié le contrôle : le module porte maintenant sa propre constante `MOIS_FORMAT_10` = 30, qui décrit l'ancien format et ne doit jamais changer. Après correction : 7 règles actives, 0 échec ; `test_i0108` 35/35 et `test_compat` relancés après cette correction (`*_apres_c10.log`) ;
- aucune erreur de script dans les journaux.

## 5. Décisions demandées

### D-1 : cinq tests ou outils vérifient le format 10

Je ne les ai pas modifiés. Chacun échoue parce qu'il décrit le comportement que I-01-08 remplace, pas à cause d'un défaut du nouveau code :

- **`test_i0103`** (5 échecs, une seule cause) : pour T-SAV-10, il fabrique une « sauvegarde v10 » en retouchant `time` et `month` d'un fichier écrit par le jeu. Ce fichier est maintenant au format 11 : la retouche change son empreinte, le chargement attend l'accord du joueur, et la suite échoue en cascade.
  - Adaptation proposée : fabriquer un vrai fichier de format 10 (version 10, horloge à plat, sans `meta`), avec la même date et le même emprunt. Le contrôle reste le même.
- **`test_i0104`** (1 échec) : « identifiants renumérotés à partir de 1 (format 10, pas d'identifiants sauvegardés) ».
  - Adaptation proposée : « identifiants et compteurs identiques avant et après le chargement (format 11) ».
- **`test_i0105`** (1 échec) : « la file d'attente repart vide (sauvegarde : format 11, I-01-08) », avec un compteur d'événements remis à 1.
  - Adaptation proposée : « file d'attente et prochain identifiant repris tels qu'à la sauvegarde ».
- **`test_phase45`** (1 échec) : exige `version == 10`.
  - Adaptation proposée : exiger la version courante (11) ; les autres conditions (secours, délai de grâce, budget d'éclairage) restent, et elles passent déjà.
- **`compare_determinisme.py`** : compare aussi `meta`.
  - Adaptation proposée : ignorer `meta.saved_unix` et `meta.saved_local`, comme les outils ignorent déjà `date` au format 10.

| Option | Contenu | Recommandation |
|---|---|---|
| **A** | Adapter les cinq comme décrit, un contrôle à la fois, puis relancer la série | **Recommandée** : chaque contrôle garde son but ; seule la forme du fichier attendu change |
| B | Ne rien modifier et noter ces échecs comme connus | Déconseillée : la série resterait rouge, et ces contrôles ne protégeraient plus rien |

### D-2 : disposition du fichier au format 11

`07_01` §6.1 montre un fichier rangé par familles (`map`, `governance`, `economy`…). J'ai gardé les clés de premier niveau du format 10 à leur place et ajouté les nouvelles sections. Les familles qui n'ont pas encore de données seront créées par les lots qui les apportent.

| Option | Contenu | Recommandation |
|---|---|---|
| **A** | Garder cette disposition (clés du format 10 en place, sections ajoutées au fil des lots) | **Recommandée** : plus petit changement ; la plupart des tests existants lisent le fichier tel quel ; tout le reste du §6 est appliqué (meta en tête, empreinte, identifiants, couleurs, écriture atomique) |
| B | Ranger dès maintenant tout le fichier par familles, comme au §6.1 | Possible plus tard, en une intervention à part ; elle demanderait d'adapter la plupart des tests qui lisent le fichier |

## 6. Critères d'acceptation

- **Les 3 sauvegardes de test et l'emplacement 3 se chargent : atteint** pour `ville_3`, `ville_6` et `ville_8` (§4.1) et pour l'emplacement 3 (`test_compat`). `ville_7` est le fichier volontairement abîmé par `test_etat` : il est refusé, comme avec le code d'avant, et la ville en cours est gardée.
- **Arrêt simulé à chaque étape de l'écriture sans perte : atteint** (T-SAV-02, 5 étapes).
- **10 références cassées → 10 réparations, population conservée : atteint** (T-SAV-07).
- Tests prévus : T-SAV-01 à 07, 12 à 14 exécutés ; `test_compat`, `test_etat`, `test_menages` verts.
- Série complète : verte, sauf les cinq tests ou outils qui vérifient le format 10 (décision D-1).

## 7. Risques restants

- **Retour à un code d'avant** : une sauvegarde au format 11 n'y est pas lisible. Le code d'avant la refuse proprement (« version plus récente »), et `ville_N.v10.json` garde la ville au format 10.
- **Disque plein réel, fichier verrouillé sous Windows** : simulés seulement. Le renommage sous Windows (`DirAccess.rename_absolute`) est à vérifier sur le PC du propriétaire ; en cas d'échec, l'ancien fichier reprend sa place et un message s'affiche.
- **Formats 1 à 9** : vérifiés sur des fichiers fabriqués, pas sur de vrais fichiers de ces révisions.
- **Ménage sans logement valide** : retiré avec ses membres, faute d'état « Hébergé » avant le lot L3 ; le rapport le dit, et le joueur est prévenu au-delà de 5 %.
- **Satisfaction remise depuis le fichier** : elle reste celle du moment de la sauvegarde jusqu'au calcul suivant. Sur 62 jours, la partie est identique à celle du code d'avant (§4.2).
- **Taille** (mesurée) : la ville de `test_phase45` occupe 437 Ko au format 11 (1 384 bâtiments, 4 257 personnes), contre 454 Ko au format 10 pour une ville voisine (1 391 bâtiments, 4 217 personnes) : les identifiants ajoutés sont compensés par les couleurs raccourcies.

## 8. Validation demandée

Valider I-01-08 et répondre aux décisions D-1 et D-2. La suite (I-01-09 à I-01-11) attend : I-01-09 dépend de I-01-08, et la série doit être verte avant d'avancer.

## Avenant (12 déc. 2026) : validation et adaptation des tests (D-1 A, D-2 A)

Validé par le propriétaire le 12 déc. (« Validez-vous I-01-08, avec l'option A pour D-1 et D-2 »). Point de restauration avant l'adaptation des tests : `avant-I-01-08-tests`.

Adaptations faites, chacune marquée « Décision D-1 A du 12 déc. 2026 » dans le fichier :
- `test_i0103` : T-SAV-10 fabrique un vrai fichier de format 10 (`_vers_v10` : sans `meta` ni sections du format 11, horloge à plat, références par rang, couleurs en nombres) avant de retirer `month_start` ;
- `test_i0104` : « identifiants des personnes et compteurs identiques à la sauvegarde (format 11) », relevés aussitôt après le chargement ;
- `test_i0105` : « file d'attente et prochain identifiant repris tels qu'à la sauvegarde (format 11) », relevés aussitôt après le chargement ;
- `test_phase45` : version courante du format au lieu de 10 ;
- `compare_determinisme.py` : `meta.saved_unix` et `meta.saved_local` ignorés.

Résultats (journaux `journaux_I-01-08/tests_adaptes/`) :
- `test_i0103` 15/15 (sauvegarde v10 relue au 28 février, fin de mois le lendemain, une seule mensualité) ;
- `test_i0104` 17/17 (2 717 identifiants de personnes retrouvés, compteurs identiques) ;
- `test_i0105` 22/22 (file de 2 événements et prochain identifiant 154 repris) ;
- `test_phase45` 29/29 ;
- `compare_determinisme.py` sur les fichiers de la série : « IDENTIQUES ».

La série complète a été relancée après ces adaptations ; son résultat figure dans le rapport de I-01-09.
