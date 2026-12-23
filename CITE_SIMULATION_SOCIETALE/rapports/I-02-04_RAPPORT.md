# I-02-04 — Formation et séparation des ménages (lot L2, démographie)

Rédigé le 13 décembre 2026. **Décisions D-23 à D-27 : options A accordées** (« oui vasy, je prends tes recommandations »). **Validée le 13 déc. avec les options A pour D-28 à D-32** (« Je valide I-02-04, options A pour D-28 à D-32 »). Après validation : D-28 A appliquée à `test_i0203` (37/40 dans le projet) ; D-29 à D-32 ne changent aucun code dans I-02-04. Étiquette `I-02-04`. Détail au §11. Les §2 à §5 sont l'audit, tel qu'il a été présenté avant les décisions.

## 1. État initial et point de restauration

- I-02-03 validée le 13 déc. avec les options A pour D-19 à D-22, étiquette `I-02-03` (commit f0c5728).
- I-02-04 lancée le 13 déc. (« vasy je valide », en réponse à la proposition de lancer I-02-04).
- Point de restauration : `avant-I-02-04`, sur le commit f0c5728.

## 2. Audit (lecture seule)

**Ce que demande la feuille de route (09 §5).**
- Les transitions de 05_01 §C.6 : départ du foyer, mise en couple, séparation, recomposition, avec leurs probabilités [PI].
- Fichiers : `bench/demography.gd` et `bench/citizens.gd`. La recherche de logement passe par `_find_home` ; le déménagement par `_move_household`. La feuille de route cite les lignes 269 et 301, qui ont bougé depuis : ces fonctions sont aujourd'hui aux lignes 487 et 519.
- Logement plein : recherche d'un autre logement, sinon échec compté (`leave_fail`).
- Tests : T-DEM-11, T-DEM-17 et T-OBL-02.
- Critères : aucun logement au-delà de sa capacité ; événements de formation et de séparation présents ; INV-02 vrai (chaque personne dans un seul ménage, chaque ménage dans un logement existant).
- Et, par la décision D-20 A : **le contrôle complet de T-DEM-09** (taux bruts sur 72 jours) revient dans cette intervention.

**Les règles de 05_01 §C.6, en bref.**

| Transition | Qui | Probabilité par année de vie [PI] | Résultat |
|---|---|---|---|
| Départ du foyer | Adulte de 18 à 30 ans chez ses parents | 0,15 à 18 ans, jusqu'à 0,35 à 25 ans | Ménage d'une personne s'il trouve un logement abordable ; sinon il reste, et retente l'année suivante. Après 2 échecs, il quitte la ville avec la probabilité 0,3 |
| Mise en couple | Adulte seul de 20 à 50 ans | 0,10 | Femme-homme, ou même sexe (3 %). Partenaire parmi les adultes seuls de la ville, à ± 8 ans ; sinon, avec la probabilité 0,4, il arrive de l'extérieur. Les deux ménages s'installent dans le plus grand logement s'il a la place, sinon ils cherchent un logement |
| Séparation | Couple | 0,02 | Un adulte part et forme un ménage ; les enfants restent avec l'autre. Recherche de logement, sinon départ de la ville |
| Recomposition | Adulte seul avec enfants | Comme la mise en couple | Fusion des ménages |

Après chaque transition, le profil du ménage est recalculé : retraité si tous les adultes sont retraités ; étudiant si tous sont étudiants ; monoparental s'il a 1 adulte avec enfants ; sinon il garde son niveau (modeste, intermédiaire ou aisé).

**Ce qui existe déjà.**
- **Le compteur d'échecs** `_lfail` (`leave_fail` de 05_01) est prévu depuis I-02-01, sauvegardé, toujours à 0 (`citizens.gd:97`).
- **Les ménages** n'ont aucun lien explicite entre deux personnes. Le couple est une règle :
  - à l'arrivée, les deux premiers adultes tirés forment un couple, à 5 ans d'écart au plus (`COUPLE_GAP`, `citizens.gd:62`) ;
  - pour les naissances (I-02-03), le couple est l'adulte le plus âgé et le suivant, s'ils ont 5 ans d'écart au plus (`demography.gd:417`).
- **La recherche de logement** (`_find_home`) tire 12 bâtiments au hasard, garde ceux qui ont la place et dont le loyer est sous un plafond, et prend le moins cher.
- **Le revenu d'un adulte** dépend du profil du ménage : le salaire du profil s'il a un emploi (1 450 à 4 200 €), sinon l'aide de 950 € (`households.gd:209`).
- **Les fonctions sur les personnes** existent pour les naissances et les décès (`born`, `die`, `split`, `after_death`). Il n'y a pas encore de fonction qui fasse passer une personne d'un ménage à un autre.
- **Ménages avec ou sans agents** : un ménage est soit tout en agents (poids 1), soit tout en personnes sans agent (poids ≥ 1). `_demote` fait passer un ménage d'agents en ménage sans agents ; l'inverse n'existe pas.
- **Les événements** : 05_01 §J prévoit `menage_forme` (avec un motif : décohabitation, couple, séparation) et `menage_separe`. Le plan de tests (T-OBL-02) attend `mise_en_couple` et `decohabitation`. Les deux documents ne disent pas la même chose (décision D-24).

**Mesures sur une ville de jeu** (sonde en lecture seule, `journaux_I-02-04/audit/sonde_i0204.gd` et `.log`). Même ville que `test_i0203` (4 062 habitants avec agents), puis 60 jours de naissances et de décès :

| Relevé | Jour 0 | Jour 30 | Jour 60 |
|---|---|---|---|
| Jeunes de 18 à 30 ans chez leurs parents | 4 | 616 | 650 |
| dont en emploi | 4 | 412 | 450 |
| Ménages de 3 adultes ou plus | 4 | 369 | 602 |
| Adultes seuls de 20 à 50 ans sans enfant (femmes / hommes) | 101 / 111 | 68 / 84 | 42 / 61 |
| Adultes seuls avec enfants | 171 | 75 | 6 |
| Couples femme-homme / femme-femme / homme-homme | 1 081 / 23 / 13 | 952 / 21 / 13 | 805 / 21 / 12 |
| Places libres (capacité − habitants) | 5 166 | 5 276 | 5 508 |
| Bâtiments d'habitation avec au moins 1 place (sur 759) | 457 | 528 | 610 |

- **Il y a de la place.** La capacité est de 9 228 personnes pour 4 062 habitants. Plus de la moitié des immeubles ont au moins une place. Ce qui bloque les naissances (D-22), c'est que les familles vivent dans les immeubles qui se sont remplis, pas un manque de logements en ville.
- **Les enfants deviennent adultes chez leurs parents.** Il y en a 650 au 60ᵉ jour, et 602 ménages de 3 adultes ou plus. C'est ce qui manquait à T-DEM-09 (D-20).
- **Le loyer d'un ménage d'une personne** dans les immeubles qui ont de la place va de 449 à 823 € (médian 564 à 608 €). Comparé au revenu d'un jeune adulte :
  - **chômeur (950 €)** : aucun logement sous 40 % de son revenu ; 71 à 223 immeubles sous 54 % ;
  - **emploi modeste (1 450 €)** : 175 à 331 immeubles sous 40 %, presque tous sous 54 % ;
  - **intermédiaire ou aisé** : tous.
  - La ville de test n'a pas de logement social. Dans une ville qui en a, les profils modestes y passent en premier (loyer divisé par deux).

**Constat 1 : un jeune chômeur ne quitte presque jamais le foyer, puis quitte la ville.** Avec la règle des arrivées (40 %, puis 54 % du revenu), il trouve rarement. Après 2 échecs, 05_01 le fait partir de la ville avec la probabilité 0,3. Environ un tiers des jeunes chez leurs parents sont sans emploi. Avec D-14 A, chaque départ réduit la demande d'installation. C'est la règle de 05_01 ; je la signale pour son effet sur la population (décision D-27).

**Constat 2 : l'écart d'âge du couple.** 05_01 tire le partenaire à ± 8 ans, mais les naissances d'I-02-03 ne reconnaissent un couple qu'à 5 ans d'écart au plus. Un couple formé à 7 ans d'écart serait compté comme « mère seule » pour les naissances (0,10 au lieu de 1). C'est la décision D-23.

**Constat 3 : ménages avec et sans agents.** Un couple peut réunir une personne avec agent et une personne sans agent. Cela n'arrive qu'au-delà de 10 000 agents, quand des ménages pondérés existent. Le ménage fusionné doit être tout l'un ou tout l'autre. Je propose qu'il devienne sans agents (`_demote` existe), ce qui ne change pas la population. Cela ne me paraît pas demander une décision : je le note au §4.

**Constat 4 : le coût.** Le traitement quotidien coûte déjà 5 à 5,6 ms à 10 000 personnes sur la machine de travail (D-21 A, à mesurer sur votre PC). Les transitions s'ajoutent dans le même parcours. La recherche d'un partenaire ne parcourt pas toute la ville : comme `_find_home`, elle tire quelques ménages au hasard (§4). J'estime le surcoût faible, et je le mesurerai.

**Constat 5 : T-DEM-09 revient (D-20 A).** Avec la décohabitation et les mises en couple, de nouveaux couples se forment. Je ne sais pas encore si cela suffit à tenir la natalité dans [7 ; 13] ‰ sur 72 jours : les probabilités de 05_01 sont toutes [PI]. Je le mesurerai. Si le test échoue encore, je vous présenterai le résultat sans toucher aux paramètres.

## 3. Décisions D-23 à D-27 (options A retenues le 13 déc.)

### D-23 — Qui est en couple — **option A retenue**

- **A (recommandée) : garder la règle d'I-02-03, sans nouvelle donnée.** Le couple, c'est l'adulte le plus âgé du ménage et le suivant, à 5 ans d'écart au plus. Le partenaire est donc tiré à ± 5 ans, au lieu de ± 8 dans 05_01 (valeur [PI]). Un « enfant adulte » est un adulte d'au moins 18 ans de moins que l'adulte le plus âgé du ménage. Pas de changement de sauvegarde.
- **B : un lien explicite entre partenaires.** Un champ nouveau par personne (l'identifiant du partenaire), sauvegardé ; les anciennes sauvegardes sont reconstruites avec la règle A. Le ± 8 ans de 05_01 est gardé, et les naissances lisent le lien. C'est plus juste, mais plus de code, et une donnée de plus dans la sauvegarde.
- **C : porter l'écart du couple à 8 ans partout** (arrivées et naissances comprises). Cela change le tirage des arrivants et les naissances d'I-02-03.

### D-24 — Noms des événements — **option A retenue**

05_01 §J et le plan de tests (T-OBL-02) ne nomment pas les événements de la même façon.

- **A (recommandée) : suivre 05_01 §J.** Deux événements : `menage_forme`, avec le motif (décohabitation, couple, séparation, recomposition), et `menage_separe`. T-OBL-02 vérifie le motif.
- **B : suivre le plan de tests.** Quatre événements : `decohabitation`, `mise_en_couple`, `separation`, `recomposition`.

### D-25 — Mise en couple sans logement assez grand — **option A retenue**

05_01 dit que le couple cherche un logement si le plus grand des deux est trop petit, mais pas ce qui se passe s'il n'en trouve pas.

- **A (recommandée) : le couple ne se forme pas cette année-là**, et chacun retente l'année suivante. Pas d'échec compté, pas de départ de la ville.
- **B : le couple se forme quand même et quitte la ville.** C'est une perte d'habitants de plus.

### D-26 — Ménages pondérés — **option A retenue**

- **A (recommandée) : comme les naissances et les décès.** Le nombre de copies touchées est tiré (loi binomiale). Chaque copie touchée est détachée en un ménage de poids 1, puis traitée comme un ménage ordinaire ; 20 copies au plus par ménage et par année de vie, comme les déménagements (`MOVE_COPIES`). La fusion de tous les 3 jours regroupe ensuite les ménages identiques.
- **B : traiter les copies en bloc.** Toutes les copies touchées forment un seul ménage de poids k, dans un même immeuble qui a la place pour toutes. C'est moins d'enregistrements, mais un immeuble avec k places est rarement trouvé, et le partenaire d'un couple devrait lui aussi venir en k copies.

### D-27 — Ce qu'un jeune adulte peut payer pour quitter le foyer — **option A retenue**

- **A (recommandée) : la règle des arrivées, appliquée à son propre revenu.** D'abord un loyer sous 40 % du revenu, sinon sous 54 %. Le revenu est le salaire du profil de ses parents s'il a un emploi, sinon l'aide de 950 €. Constat 1 : un jeune chômeur trouve rarement, et après 2 échecs il quitte la ville avec la probabilité 0,3, comme le prévoit 05_01.
- **B : idem, mais un jeune chômeur ne compte pas d'échec.** Il reste chez ses parents sans quitter la ville, jusqu'à ce qu'il ait un emploi. Cela s'écarte de 05_01.
- **C : le loyer est comparé au revenu de tout le ménage d'origine** (aide des parents). Cela s'écarte davantage de 05_01, et il partirait presque toujours.

## 4. Ce que je ferais, sans décision nouvelle (05_01 §C.6, §E.2, §F.2, §J)

**Dans `demography.gd`, à la suite du traitement d'un ménage (F.2) :** décès, passages, naissance, puis :
- **départ du foyer** de chaque enfant adulte de 18 à 30 ans : probabilité 0,15 à 18 ans, montant en ligne droite jusqu'à 0,35 à 25 ans, puis 0,35 jusqu'à 30 ans. S'il ne trouve pas de logement, `leave_fail` + 1 ; à partir de 2 échecs, départ de la ville avec la probabilité 0,3 ;
- **mise en couple** d'un adulte seul de 20 à 50 ans, avec ou sans enfants (recomposition) : probabilité 0,10. Le type de couple est tiré (même sexe : 3 %). Le partenaire est cherché parmi 30 ménages tirés au hasard : un adulte seul du sexe voulu, à l'écart d'âge retenu (D-23). Je lis « adulte seul » comme le seul adulte de son ménage : un jeune chez ses parents quitte d'abord le foyer, puis peut se mettre en couple. Sinon, avec la probabilité 0,4, un partenaire arrive de l'extérieur : une personne nouvelle, datée et sexuée comme les arrivants, sans emploi ;
- **séparation** d'un couple : probabilité 0,02. L'adulte qui part est tiré au hasard ; les enfants restent avec l'autre. Sans logement, il quitte la ville ;
- **fusion** dans le logement du ménage le plus grand s'il a la place (capacité en personnes, §C.8), sinon dans un autre logement abordable pour le revenu du couple ; sinon D-25. Le ménage formé ne dépasse jamais 6 membres (`MAX_MEM`) : au-delà, la mise en couple est refusée.

**Dans `citizens.gd`**, appelées par la démographie seulement (règle C-14 étendue) :
- une fonction qui fait passer une personne d'un ménage à un autre, avec ses comptes par logement (habitants, adultes, emplois), son logement, et son trajet recalculé ;
- une fonction qui crée un ménage d'une personne dans un logement donné.
- Une personne avec agent garde son agent, son emploi et son école ; seul son logement change.

**Profil recalculé** après chaque transition, selon §C.6 :
- retraité si tous les adultes sont retraités ;
- monoparental si 1 adulte avec enfants ;
- sinon le niveau gardé. Un jeune qui quitte un ménage monoparental prend le profil modeste (le salaire monoparental, 1 550 €, est proche du modeste, 1 450 €) ;
- « étudiant si tous les adultes sont étudiants » ne s'applique pas encore : le statut étudiant n'existe pas (point ouvert depuis I-02-01, à traiter avec 05_02). Un ménage au profil étudiant garde son profil.

**Population et demande d'installation (D-14 A).** Les transitions internes ne changent ni la population ni la demande. Un partenaire venu de l'extérieur ajoute 1 à la demande, comme une naissance. Un départ de la ville après des échecs, ou une séparation sans logement, la diminue, comme les autres départs (événement `depart`, motif « décohabitation » ou « séparation »).

**Événements** : selon D-24, sans bandeau ; comptés pour le résumé de la semaine.

**Gestion, page Logement** : le tableau de l'année de vie gagne les lignes « mises en couple », « départs du foyer », « séparations » et « jeunes partis faute de logement ».

**Sauvegarde** : les compteurs nouveaux vont dans la clé facultative `demo` existante ; `leave_fail` est déjà sauvegardé. Avec D-23 A, aucun champ nouveau, pas de migration, format 11 inchangé.

**Contrôle du code** : C-14 étendue aux deux fonctions nouvelles.

## 5. Tests proposés à l'audit (ce qui a été exécuté est au §7)

Nouveau `outils/tests/test_i0204.gd` :
- **T-OBL-02** (08 §3) : deux adultes seuls de 28 et 30 ans dans deux logements, un ménage avec un enfant de 20 ans, un seul logement libre. Probabilités forcées à 1. Résultat attendu :
  - le couple s'installe dans le plus grand des deux logements, l'autre est libéré ;
  - le jeune prend le logement libre ; sans logement libre, il reste et `leave_fail` augmente ;
  - les événements sont publiés (D-24).
- **T-DEM-11** : une mise en couple qui déborde déclenche une recherche de logement (et D-25 si rien n'est trouvé) ; une naissance reste refusée dans un logement plein.
- **Séparation** : l'adulte qui part a son ménage ; les enfants restent ; le ménage restant devient monoparental.
- **Recomposition** : un adulte seul avec enfants et un partenaire ; ménage de 6 membres au plus.
- **Départ de la ville** après 2 échecs : probabilité 0,3 mesurée sur de nombreux tirages ; la demande baisse d'autant.
- **Partenaire venu de l'extérieur** : personne nouvelle datée, population + 1, demande + 1.
- **Probabilités** : départ du foyer (0,15 à 18 ans, 0,35 à 25 ans), mise en couple (0,10), séparation (0,02), part de même sexe (3 %), mesurées sur de nombreux tirages.
- **INV-02 chaque jour** : chaque personne dans un seul ménage, chaque ménage dans un logement existant ; **aucun logement au-delà de sa capacité** ; INV-01 et comptes exacts.
- **Ménages pondérés** (selon D-26) : INV-01 et INV-02 chaque jour.
- **Agents** : un couple entre un ménage avec agents et un ménage sans agents donne un ménage sans agents ; comptes exacts.
- **Sauvegarde** : rechargement, compteurs et `leave_fail` identiques, suite identique sur 2 chargements.
- **T-DEM-17** : relancé (déjà dans `test_i0203`).
- **T-DEM-09 complet sur 72 jours** (D-20 A) : retour du contrôle des taux bruts dans `test_i0203`.
- **Coût** : mesure du traitement quotidien avec les transitions (T-DEM-13).
- **Sur 60 jours dans une ville de jeu** : nombre de jeunes chez leurs parents, couples, départs ; je les relèverai sans fourchette (05_01 n'en donne pas).
- **Contre-épreuve** : 3 défauts volontaires dans une copie (par exemple : le compte d'habitants du logement non mis à jour au départ du foyer ; `leave_fail` jamais augmenté ; un couple qui dépasse la capacité accepté).
- **Série complète**, un test à la fois, avec T-INT-09 (déterminisme) et le contrôle du code.

## 6. Réalisation (commits 791bbf4 et f6e117a)

**Dans `bench/demography.gd`.** Le traitement d'un ménage (05_01 §F.2) se poursuit, après les décès, les passages d'âge et la naissance, par les transitions de §C.6 :
- **départ du foyer** d'un enfant adulte : de 18 à 30 ans, au moins 18 ans de moins que l'adulte le plus âgé (D-23 A). Probabilité 0,15 à 18 ans, en ligne droite jusqu'à 0,35 à 25 ans, puis 0,35. Recherche d'un logement pour une personne avec la règle des arrivées sur son propre revenu (D-27 A). S'il n'en trouve pas : `leave_fail` + 1 ; à partir de 2 échecs, départ de la ville avec la probabilité 0,3 ;
- **mise en couple** du seul adulte d'un ménage, de 20 à 50 ans, avec ou sans enfants (recomposition) : probabilité 0,10. Couple de même sexe : 3 %. Le partenaire est cherché dans 30 ménages tirés au hasard : seul adulte de son ménage, du sexe voulu, à 5 ans d'écart au plus, ménage formé de 6 membres au plus. Sinon, avec la probabilité 0,4, un partenaire arrive de l'extérieur ;
- **union** : dans le logement du plus grand ménage s'il a la place, sinon dans celui de l'autre, sinon dans un logement trouvé pour tous avec la somme des revenus ; sinon rien cette année (D-25 A) ;
- **partenaire venu de l'extérieur** : une personne nouvelle, adulte, à 5 ans d'écart au plus, sans emploi. Elle a un agent si son ménage en a, sauf si le nombre d'agents est au maximum : le ménage passe alors sans agents (§E.2). Population + 1 et demande d'installation + 1, plafonnée par les logements (D-14 A) ;
- **séparation** d'un couple (les deux adultes les plus âgés, à 5 ans d'écart au plus) : probabilité 0,02. L'un des deux, tiré au hasard, part seul ; les enfants restent. Sans logement, il quitte la ville ; la demande baisse d'autant ;
- **profil recalculé** après chaque transition : retraité si tous les adultes le sont, monoparental s'il reste 1 adulte avec enfants, sinon le niveau gardé ;
- **ménages pondérés** (D-26 A) : nombre de copies touchées tiré comme pour les décès ; chaque copie est détachée en un ménage de poids 1, puis traitée ; 20 au plus par ménage et par année de vie ;
- un générateur à part, `menages_formation` (registre, sauvegardé), pour ne pas décaler les tirages des naissances et des décès ;
- compteurs de l'année et totaux, sauvegardés dans la clé facultative `demo` (12 nombres, clé `menages`) ; les sauvegardes plus anciennes se chargent sans eux.

Toutes les probabilités et les seuils sont ceux de 05_01, marqués [PI], sauf l'écart d'âge du partenaire, ramené de ± 8 à ± 5 ans (D-23 A). Le nombre de ménages tirés pour trouver un partenaire (30) est un choix de mise en œuvre, pour ne pas parcourir toute la ville.

**Dans `bench/citizens.gd`**, des fonctions appelées par la démographie seule (règle C-14) :
- `move_person` fait passer une personne d'un ménage à un autre, avec les comptes par logement (habitants, adultes, emplois) ; un ménage vidé est retiré ;
- `new_household_for` crée un ménage d'une personne dans un logement donné ;
- `relocate` et `demote_household` exposent le déménagement d'un ménage et le passage d'un ménage avec agents en ménage sans agents (§E.2) ;
- `add_partner` ajoute le partenaire venu de l'extérieur ; `leave_person` retire une personne qui quitte la ville ;
- `leave_failed`, `clear_leave_fail` et `set_profile`.
- Une personne avec agent garde son agent, son emploi et son école ; seuls son logement et son trajet changent.

**Événements** (D-24 A) : `menage_forme` (motif : décohabitation, couple ou recomposition ; ménage, logement, ménage d'origine) et `menage_separe` (ménage d'origine, nouveau ménage, logement). Sans bandeau. Le résumé de la semaine les cite (« 34 nouveaux ménages, 2 séparations »). Un départ de la ville publie `depart`, avec le motif « décohabitation » ou « séparation ».

**Gestion, page Logement** : deux tableaux pour l'année de vie en cours, « Ménages formés » (mises en couple, dont partenaire venu d'ailleurs, départs du foyer) et « Séparations et départs » (séparations, jeunes partis faute de logement, en rouge s'il y en a, séparés partis faute de logement).

**Contrôle du code** : règle C-14 étendue aux 9 fonctions nouvelles ; 13 règles, 0 échec.

**Format de sauvegarde** : 11, inchangé ; pas de migration.

**Tests** : `outils/tests/test_i0204.gd` nouveau. Dans `test_i0203`, les deux contrôles de T-DEM-09 sur 72 jours sont remis, comme le prévoyait D-20 A ; les deux contrôles ajoutés par D-20 A restent. Aucun autre test existant n'est modifié.

**Écarts avec ce que j'avais annoncé au §4.**
- « Étudiant si tous les adultes sont étudiants » ne s'applique toujours pas (pas de statut étudiant) : un ménage étudiant garde son profil.
- Pendant la mise au point, j'ai ajouté une garde : au moment de l'union, chacun doit être encore le seul adulte de son ménage. Sans elle, un adulte choisi deux fois le même jour aurait pu former un ménage de 3 adultes.

## 7. Tests exécutés

Machine de travail : 4 cœurs, sans carte graphique, Godot 4.7.2. Un test à la fois.

### `test_i0204` (nouveau) : 30 réussis, 0 échec

Journal : `journaux_I-02-04/serie/test_i0204.log` (essais de mise au point : `journaux_I-02-04/mise_au_point/`). Ce qui est vérifié :
- **fonctions** : probabilité de départ du foyer selon l'âge (0,15 à 18 ans ; 0,236 à 21 ans ; 0,35 de 25 à 30 ans ; 0 hors de 18 à 30 ans) ; niveau gardé du profil ; revenu d'un jeune adulte (salaire du profil, sinon 950 €) ;
- **T-OBL-02** sur une ville de 4 066 habitants :
  - un jeune de 20 ans chez des parents de 45 ans, départ forcé, 3 jours d'horloge : ménage d'une personne dans un autre logement, majeur, `leave_fail` à 0, événement `menage_forme` (décohabitation) avec le ménage des parents ;
  - deux adultes seuls de 28 et 30 ans, de sexes différents : un seul ménage, dans le logement du premier ; l'autre ménage retiré, sa place libérée ; population inchangée ; événement `menage_forme` (couple). Le couple formé est reconnu par les naissances (probabilité 0,12) ;
- **sans logement** (tous les immeubles mis en travaux le temps de l'essai) : le jeune reste et `leave_fail` passe à 1 ; il part au 2ᵉ essai (dans un essai de mise au point : `leave_fail` 1, 2, 3, 4, départ au 5ᵉ). Jamais avant le 2ᵉ échec. Population − 1, demande − 1, événement `depart` (décohabitation), ses parents restent ;
- **T-DEM-11** :
  - deux adultes seuls dans des logements pleins, aucun logement libre : pas de couple, rien ne change (D-25 A) ;
  - logements libres : le couple s'installe dans un troisième logement qui a la place ; les deux places sont libérées ;
  - une naissance est refusée dans un logement plein ;
- **séparation** d'un couple avec enfants : un adulte part seul, les enfants restent, le ménage devient monoparental, un événement `menage_separe` ;
- **recomposition** : adulte seul avec 2 enfants et un partenaire : 4 membres, profil recalculé, motif « recomposition » ;
- **6 membres au plus** : un ménage de 3 et un ménage de 5 ne s'unissent pas ;
- **partenaire venu de l'extérieur** : adulte de 26 ans pour 31, du sexe voulu, sans emploi, avec agent ; population + 1, demande + 1 ;
- **60 jours sans forçage** : INV-01, INV-02, aucun logement au-delà de sa capacité et comptes exacts, **chaque jour** ;
- **séparations** sur 60 jours : 445 observées pour 432,8 attendues (0,02 par couple et par année de vie) ;
- **couples de même sexe** : 16 sur 515 couples formés (3,1 %) ;
- **événements** et **résumé de la semaine** ;
- **sauvegarde** : compteurs et `leave_fail` relus à l'identique ; deux chargements du même fichier donnent la même suite sur 3 jours (couples, départs, séparations, naissances, décès, population, ménages). Ce résultat n'est pas garanti : voir D-29 ;
- **ménages pondérés** (indiv_max 500, puis fusion §E.2 : 9 ménages pondérés dans la série, 17 dans un essai de mise au point, tous de poids 2) :
  - transitions sur ces ménages : 6 copies détachées une à une dans la série (14 dans l'essai, séparations et mises en couple), comptes exacts, INV-02 et population justes après chacune (D-26 A). Les poids sont petits : 20 copies au plus n'est pas atteint ;
  - un ménage avec agents uni à un ménage sans agents devient un ménage sans agents (§E.2) ;
  - 30 jours : INV-01, INV-02, capacité et comptes exacts chaque jour.
- **coût** (mesure, sans contrôle ici) : 19,1 à 21,3 ms par jour ramenés à 10 000, en moyenne sur les 60 jours (D-31).

**Mise au point du test.** Les premiers essais (journaux `mise_au_point/`) avaient des échecs (4, puis 1), tous dus au test lui-même :
- les événements d'un appel direct ne sont livrés aux abonnés qu'à l'étape suivante de l'horloge : le test les lit désormais dans le registre du bus ;
- le départ de la ville peut arriver dès le 2ᵉ échec : le test l'admet ;
- il n'y avait pas de paire de ménages assez grande pour l'essai « 6 membres » : un ménage grandit par naissances forcées ;
- la ville « pondérée » n'avait aucun ménage de poids > 1 : le test appelle la fusion (§E.2), et j'ai ajouté l'essai D-26 sur ces ménages.

**Relevés sur 60 jours** (même ville ; sans fourchette, 05_01 n'en donne pas) :

| Relevé | Sans I-02-04 (audit, jour 60) | Avec I-02-04 (jour 64) |
|---|---|---|
| Jeunes de 18 à 30 ans chez leurs parents | 650 | 146 |
| Ménages de 3 adultes ou plus | 602 | 105 |
| Ménages | — | 2 350 (1 746 au départ) |

- En 60 jours : 625 mises en couple, dont 110 avec un partenaire venu d'ailleurs ; 1 033 départs du foyer ; 445 séparations ; 0 jeune parti faute de logement ; 34 séparés partis faute de logement.
- Population : 4 067 → 3 987 (448 naissances, 595 décès).
- Dernière année de vie : natalité 6,8 ‰, mortalité 11,0 ‰ (une seule année : chiffres très variables ; 7,5 et 6,2 ‰ dans un essai).
- Les chiffres changent un peu d'un passage à l'autre, comme dans les séries précédentes : la ville de test part d'une simulation en temps réel de 10 secondes.

**Constat 1 de l'audit, revu.** J'avais prévu qu'un jeune chômeur trouverait rarement un logement, puis quitterait la ville. Dans cette ville, aucun jeune n'est parti en 60 jours : la recherche à 54 % du revenu (950 € pour un chômeur) trouve presque toujours un logement parmi les 12 tirés. Le chemin d'échec est vérifié par l'essai « sans logement ».

### `test_i0203` (avec T-DEM-09 complet) : 35 ou 36 réussis sur 40, selon le passage

Quatre passages, un à la fois : un de mise au point, celui de la série, puis deux de plus pour voir ce qui varie. Journaux : `journaux_I-02-04/passages_i0203/`.

| Passage | Réussis | D-14 A : obtenu − attendu | Deux chargements | Mortalité 18 jours | Mortalité 72 jours | Natalité 72 jours | T-DEM-13 (à 10 000) |
|---|---|---|---|---|---|---|---|
| Mise au point | 36/40 | + 1 | échec | 12,6 ‰ | 12,9 ‰ | 5,5 ‰ | 19,9 ms |
| Série | 35/40 | + 1 | réussi | **13,4 ‰** | **13,2 ‰** | 5,3 ‰ | 18,4 ms |
| Passage 2 | 36/40 | − 2 | réussi | 12,6 ‰ | **13,1 ‰** | 5,2 ‰ | 19,4 ms |
| Passage 3 | 36/40 | + 1 | échec | 12,9 ‰ | 12,9 ‰ | 5,1 ‰ | 18,5 ms |

En gras : hors de [7 ; 13] ‰.

- **D-14 A, demande d'installation sur un traitement quotidien** : en échec à chaque passage. L'écart vaut + 1 (un partenaire venu de l'extérieur) ou − 2 (deux départs faute de logement). Ce sont les deux termes qu'I-02-04 ajoute et que le contrôle ne connaît pas. → **D-28**.
- **Deux chargements du même fichier** : en échec 2 fois sur 4 ; la suite diverge au 2ᵉ ou au 3ᵉ jour. La cause est antérieure à I-02-04. → **D-29**.
- **T-DEM-09, natalité sur 72 jours** : 5,1 à 5,5 ‰, hors de [7 ; 13] ‰ (2,7 à 2,9 ‰ en I-02-03). → **D-30**.
- **T-DEM-09, mortalité** : autour de 13 ‰, la borne haute. Sur 72 jours : 12,9 à 13,2 ‰ (2 échecs sur 4). Sur 18 jours (contrôle de D-20 A) : 12,6 à 13,4 ‰ (1 échec sur 4). En I-02-03, ce même contrôle mesurait 11,5 à 12,9 ‰. La partie est neuve : pendant ces 18 jours, il n'y a pas de décès liés aux incidents (période de grâce), seulement la table. → **D-30**.
- **T-DEM-13 (coût)** : 18,4 à 19,9 ms ramenés à 10 000, pour 2 ms visés (5,1 ms en I-02-03). → **D-31**.
- **Naissances de la 1ʳᵉ année** (D-20 A) : 30 à 49 observées pour 42 attendues ; réussi à chaque passage.
- Tous les autres contrôles réussissent à chaque passage.

**La natalité sur 72 jours, par période** (passage de mise au point, calculée d'après les relevés du journal) :

| Années de vie | Naissances | Natalité |
|---|---|---|
| 1 (jours 1 à 3) | 43 | 7,2 ‰ |
| 2 à 6 (jours 4 à 18) | 183 | 6,2 ‰ |
| 7 à 12 (jours 19 à 36) | 192 | 5,6 ‰ |
| 13 à 24 (jours 37 à 72) | 327 | 5,0 ‰ |

En I-02-03, les 12 dernières années ne donnaient que 51 naissances (0,9 ‰). Les couples qui se forment relèvent nettement la natalité, mais elle baisse encore avec le temps.

### Série complète

Journaux : `journaux_I-02-04/serie/` (script `lancer_serie_0204.sh`, résumé `resume.txt`). Un test à la fois, dans le projet ; les tests existants ne sont pas modifiés, hormis le retour de T-DEM-09 sur 72 jours (D-20 A).
- **Partie 1 (25 tests)** : tout vert, sauf `test_i0203`, **35/40** dans ce passage. Échecs :
  - D-14 A (D-28) : 4 051 → 4 047 pour 1 naissance et 6 décès ; attendu 4 046 ;
  - T-DEM-13 : 18,4 ms ramenés à 10 000 (D-31) ;
  - T-DEM-09 sur 72 jours : natalité 5,3 ‰ (D-30), et cette fois **mortalité 13,2 ‰**, au-dessus de 13 ‰ ;
  - T-DEM-09 (D-20 A), mortalité sur 18 jours : **13,4 ‰** (474 décès), au-dessus de 13 ‰. Voir ci-dessous.
  - Le contrôle « deux chargements » passe dans ce passage (voir D-29).
- `test_i0204` 30/30 ; `test_i0102` 15/15 ; `test_i0201` 24/24 ; `test_audit` : `_end_of_day` 22,2 ms (23,2 ms en I-02-03).
- J'ai arrêté la partie 1 une fois, pendant `test_i0107`, pour lancer seul `test_i0204` après l'ajout de l'essai D-26, puis je l'ai reprise à `test_i0107` (noté dans `resume.txt`).
- **Partie 2** :
  - T-INT-09 (déterminisme sur 30 jours, deux parties neuves) : **IDENTIQUES** ;
  - `test_i0111_fenetre` 9/9 sans affichage, 7/7 sous écran virtuel ;
  - `test_input` 38/38 : cette fois sans le plantage connu ;
  - contrôle du code : 13 règles, 0 échec.
- Aucune erreur de script dans aucun journal.

### Contre-épreuve

Journaux : `journaux_I-02-04/contre_epreuve/` (script, différences et journaux). Dans une copie du projet, un défaut volontaire à la fois, puis `test_i0204`. Les trois sont repérés, au bon endroit :

| Défaut | Résultat | Repéré par |
|---|---|---|
| 1. `move_person` ne tient plus le compte des logés | 18/30, 12 échecs | Les comptes exacts (« logés : 29 à 93 immeubles faux ») dès la ville de départ (les transitions jouent pendant sa mise en route), T-OBL-02, T-DEM-11, les 60 jours, D-26 |
| 2. `leave_failed` ne compte plus les échecs | 28/30, 2 échecs | Les deux essais « sans logement » (`leave_fail` reste à 0, personne ne part) |
| 3. `_join` ne vérifie plus la place chez l'hôte | 17/30, 13 échecs | T-DEM-11 (« capacité 6 pour 7 »), D-25 A, le contrôle de capacité de chaque jour |

### Proposés à l'audit, non exécutés

- **La probabilité de mise en couple (0,10) mesurée sur de nombreux tirages.** Le taux effectif dépend de la recherche du partenaire (30 ménages tirés, puis 0,4 pour un partenaire venu d'ailleurs) : il n'est pas égal à 0,10. Seule la part de même sexe est mesurée.
- **Le départ de la ville (0,3) mesuré sur de nombreux tirages.** Un seul cas est vérifié : départ au 5ᵉ échec, jamais avant le 2ᵉ.

## 8. Décisions nouvelles

### D-28 — `test_i0203` : le contrôle de la demande d'installation ignore I-02-04 — **option A retenue**

Le contrôle D-14 A attend : demande + naissances − décès − enfants placés. Avec I-02-04, la demande change aussi quand un partenaire arrive de l'extérieur (+ 1) et quand quelqu'un quitte la ville faute de logement (− 1). C'est voulu (D-14 A, appliquée aux nouveaux cas). Je ne modifie pas un test existant sans votre accord.

- **A (recommandée) : ajouter les deux termes au contrôle.** La valeur attendue devient : demande + naissances − décès − enfants placés + partenaires venus d'ailleurs − personnes parties faute de logement. Une ligne change dans `test_i0203`, plus le libellé du contrôle.
- **B : garder le contrôle tel quel**, en échec connu. Il a échoué aux 4 passages (écarts + 1, + 1, − 2, + 1).
- **C : arrêter les transitions** le temps de ce contrôle. Je ne le recommande pas : le test ne verrait plus le jeu tel qu'il tourne.

### D-29 — Deux chargements du même fichier ne donnent pas la même suite (défaut antérieur) — **option A retenue**

**Ce qui est mesuré** (sonde `journaux_I-02-04/chargement/sonde_chargement.gd` et ses journaux). La sonde charge deux fois la même sauvegarde et compare tout l'état sauvegardé, jour après jour :
- **juste après le chargement**, tout ce qui est sauvegardé est identique ;
- mais les grilles de criminalité, de valeur foncière, de pollution et de bruit ne le sont pas. Elles ne sont pas sauvegardées : le jeu les recalcule ;
- **dès le 1ᵉʳ jour**, l'usure des bâtiments, leur satisfaction et l'argent divergent ; puis les emplois et les logements.

**C'est antérieur à I-02-04** : la même sonde, sur une copie à l'étiquette `I-02-03`, montre les mêmes écarts (`sonde_chargement_I-02-03.log`). Le contrôle de `test_i0203` passait jusqu'ici parce que les naissances et les décès ne dépendaient pas des logements. Avec I-02-04, les départs et les unions passent par la recherche de logement, qui lit les loyers, donc l'état des bâtiments.

**Cause probable** : le recalcul des effets (pollution, bruit, couverture, valeur foncière, criminalité) part de caches gardés en mémoire d'une partie à l'autre, et peut-être du trafic en cours, qui n'est pas sauvegardé. Je ne l'ai pas encore localisée précisément. C'est du ressort de la sauvegarde (lot L1), pas de la démographie.

- **A (recommandée) : une intervention courte et séparée, avant I-02-05.** Elle localiserait la cause et ferait recalculer les effets au chargement à partir des seules données sauvegardées. D'ici là, le contrôle de `test_i0203` échoue environ un passage sur deux (2 sur 4). Celui de `test_i0204` a réussi à chacun des 4 passages journalisés, mais il peut échouer pour la même raison.
- **B : la corriger dans I-02-04.** Je ne le recommande pas : ce n'est pas le périmètre de l'intervention, et cela mêlerait deux changements.
- **C : ne rien faire**, et suivre le point dans les séries suivantes.

### D-30 — T-DEM-09 sur 72 jours : natalité sous 7 ‰, mortalité à la borne de 13 ‰ — **option A retenue**

**Natalité.** Avec les couples, la natalité sur 72 jours passe de 2,7 à 2,9 ‰ (I-02-03) à **5,1 à 5,5 ‰** selon les passages. Elle baisse encore au fil des années (7,2 ‰ la 1ʳᵉ année, 5,0 ‰ les 12 dernières, §7). Toutes les probabilités en jeu (mise en couple 0,10, partenaire venu d'ailleurs 0,4, fécondité, séparation 0,02) sont des [PI]. Je ne sais pas laquelle pèse le plus. Je n'ai touché à aucune.

**Mortalité.** Elle tourne autour de 13 ‰ : 12,9 à 13,2 ‰ sur 72 jours (2 échecs sur 4) ; 12,6 à 13,4 ‰ sur 18 jours (1 échec sur 4, contrôle de D-20 A, qui passait en I-02-03 avec 11,5 à 12,9 ‰). Pendant ces 18 jours, la partie est neuve : pas de décès liés aux incidents, seulement la table. I-02-04 ne fait mourir personne : un départ de la ville n'est pas un décès. Je n'ai pas trouvé pourquoi la mortalité serait plus haute. La piste des tirages irréguliers (D-32) est réelle, mais trop faible pour l'expliquer. Il peut s'agir du hasard : l'écart-type d'un passage est d'environ 0,6 ‰ sur 18 jours.

- **A (recommandée) : garder T-DEM-09 en échec connu jusqu'à I-09-02** (équilibrage, qui remplace les [PI] par des valeurs calibrées sur 5 graines et 2 types de carte). Régler un paramètre sur ce seul test risquerait le surcalibrage, que la feuille de route veut justement éviter. Les mesures restent affichées à chaque passage.
- **B : chercher maintenant ce qui pèse le plus**, dans une copie, sans rien changer au jeu : le paramètre qui tient la natalité, et si la hausse de la mortalité est réelle (plus de passages). Puis vous présenter les résultats. C'est une mesure de plus, sans décision de réglage.
- **C : élargir la fourchette du test.** Je ne le recommande pas : elle vient de 05_01.

### D-31 — Coût du traitement quotidien : 18 à 21 ms à 10 000 personnes — **option A retenue**

T-DEM-13 mesure **18,4 à 19,9 ms par jour, ramenés à 10 000 personnes** dans `test_i0203` (4 passages), et 19,1 à 21,3 ms en moyenne sur 60 jours dans `test_i0204` (machine de travail), pour 2 ms visés. C'était 5,1 ms en I-02-03 (D-21 A : attendre la mesure sur votre PC).

- **D'où vient le surcoût.** Je l'ai mesuré pendant la mise au point, avec une instrumentation retirée depuis, sur 60 jours à 4 000 personnes :
  - les transitions coûtent environ 4,5 ms par jour ;
  - la moitié environ est la recherche de logement : environ 27 recherches par jour, de 80 µs chacune (jusqu'à 24 bâtiments examinés, en deux passes : 40 %, puis 54 % du revenu) ;
  - le reste : la recherche de partenaire, et le déplacement des personnes.
- **Pourquoi autant de transitions.** Une année de vie dure 3 jours de jeu : une ville de 4 000 habitants compte environ 17 départs du foyer, 10 mises en couple et 7 séparations par jour.
- **À 10 000 personnes, 20 ms dépassent la durée d'une image** (16,7 ms à 60 images par seconde). Le traitement a lieu une fois par jour de jeu, en une seule image : ce serait probablement un à-coup visible une fois par jour. Votre PC est sans doute plus rapide que la machine de travail ; je ne l'ai pas mesuré.
- **05_01 §F.4 prévoit le recours :** « si elle est dépassée, le traitement du jour est découpé en 4 tranches sur les heures simulées ».

Options :
- **A (recommandée) : une intervention dédiée juste après I-02-04, avant I-02-05.** Elle découperait le traitement du jour en 4 tranches (§F.4), sans changer les règles, puis mesurerait le coût par tranche. Le tirage des ménages par tranche change l'ordre des tirages, pas leurs lois.
- **B : comme D-21 A, attendre la mesure sur votre PC** avant de décider.
- **C : réduire d'abord le coût de la recherche de logement.** Par exemple, garder les loyers calculés dans la journée. C'est moins sûr : les loyers dépendent d'effets recalculés par étapes au fil des images.

### D-32 — Une personne qui change de ménage est tirée irrégulièrement — **option A retenue**

**Ce qui est mesuré** (sonde `journaux_I-02-04/tirages/`, compteur ajouté dans une copie seulement) : sur 30 jours, à 4 000 habitants, l'intervalle entre deux tirages de décès d'une même personne.
- Personnes restées dans leur ménage : **29 649 intervalles, tous de 3 jours** (une année de vie).
- Les 749 personnes qui ont changé de ménage : 6 299 intervalles de 3 jours ; **436 de 1 ou 2 jours** (tirées deux fois dans la même année de vie) ; **126 de 4 à 6 jours** (tirage en retard ou manqué).

**La cause.** Un ménage est traité le jour où son identifiant, divisé par 3, laisse le reste du jour (05_01 §F.2). Une personne qui change de ménage change donc de jour de traitement : départ du foyer, union, séparation. C'est un écart de mon implémentation avec « un traitement par année de vie ». Il touche les décès, les naissances et les transitions.

**Son poids.** Il touche 1,5 % des intervalles, presque tous chez de jeunes adultes, dont la mortalité est d'environ 1 ‰ par an. Cela fait moins d'un décès de plus par mois dans cette ville. C'est sans effet mesurable sur les taux, mais c'est inexact.

- **A (recommandée) : le traiter dans l'intervention de découpage proposée en D-31 A**, qui réorganise de toute façon le traitement du jour. Par exemple, chaque personne garderait le jour de son dernier traitement ; c'est une donnée de plus, sauvegardée, avec une migration.
- **B : le corriger tout de suite dans I-02-04, en partie.** Un nouveau ménage recevrait un identifiant traité le même jour que le ménage d'origine. Cela règle les départs du foyer et les séparations, pas les unions (l'invité rejoint le jour de l'hôte).
- **C : l'accepter** et le noter dans les points ouverts.

## 9. Critères d'acceptation (09 §5)

| Critère | Atteint ? |
|---|---|
| Aucun logement au-delà de sa capacité | Oui : vérifié chaque jour sur 60 jours (ville avec agents) et 30 jours (ménages pondérés), et après chaque essai forcé |
| Événements de formation et de séparation présents | Oui : `menage_forme` (3 motifs), `menage_separe`, `depart` avec motif ; cités par le résumé de la semaine |
| INV-02 vrai | Oui : chaque jour, chaque personne dans un seul ménage, chaque ménage dans un logement d'habitation existant |
| T-OBL-02 | Oui |
| T-DEM-11 | Oui (mise en couple qui déborde, D-25, naissance refusée) |
| T-DEM-17 | Oui (dans `test_i0203`) |
| T-DEM-09 complet sur 72 jours (D-20 A) | Non : natalité 5,1 à 5,5 ‰ ; mortalité 12,9 à 13,2 ‰, à la borne (D-30) |
| T-DEM-13 (coût ≤ 2 ms à 10 000) | Non : 18,4 à 21,3 ms selon le test et le passage (D-31) |
| Sauvegarde : relue, même suite sur 2 chargements | Relue : oui. Même suite : oui dans `test_i0204` (4 passages) ; dans `test_i0203`, 2 passages sur 4, pour une cause antérieure (D-29) |
| Anciennes sauvegardes | Format 11 inchangé. Les compteurs nouveaux, absents des fichiers d'avant, partent de 0. `test_i0107`, `test_i0108` et `test_compat` passent |

## 10. Points ouverts

- **D-29 A, D-31 A et D-32 A** : deux interventions à faire avant I-02-05 (§11).
- **Mesure sur votre PC** : le coût de la démographie (D-21, D-31) s'ajoute aux mesures en attente.
- **Statut étudiant** : toujours absent (depuis I-02-01) ; le profil « étudiant » n'est pas recalculé.
- **Natalité dans les immeubles pleins** (D-22 A) : inchangé.
- **Une ville de jeu perd des habitants** : 4 067 → 3 987 en 60 jours (448 naissances, 595 décès). Les couples relèvent la natalité, mais pas assez pour compenser (D-30).

## 11. Après validation (13 déc.)

Journal : `journaux_I-02-04/validation/test_i0203.log`.
- **D-28 A** : dans `test_i0203`, la valeur attendue du contrôle D-14 A reçoit les deux termes nouveaux (+ partenaires venus d'ailleurs − personnes parties faute de logement) ; le libellé et le détail affiché suivent. 13 lignes changent.
  - Le contrôle passe : 4 061 → 4 057 pour 6 naissances et 10 décès.
  - Dans ce passage, les deux termes nouveaux valaient 0 : ils n'ont pas encore été vus à l'œuvre dans ce contrôle. Ils seront affichés à chaque passage.
- **D-29 A** : rien ne change dans I-02-04. Une intervention courte et séparée, avant I-02-05, rendra le chargement déterministe. Le contrôle « deux chargements » de `test_i0203` reste fragile d'ici là ; il a réussi dans ce passage.
- **D-30 A** : rien ne change. T-DEM-09 reste en échec connu jusqu'à I-09-02 : natalité 5,3 ‰ et mortalité 13,2 ‰ dans ce passage ; mortalité sur 18 jours 12,8 ‰ (réussie).
- **D-31 A** et **D-32 A** : rien ne change dans I-02-04. Une intervention dédiée, avant I-02-05, découpera le traitement du jour en 4 tranches (05_01 §F.4) et réglera le jour de traitement des personnes qui changent de ménage. T-DEM-13 dans ce passage : 21,3 ms ramenés à 10 000.
- **`test_i0203` dans le projet : 37/40.** Échecs : T-DEM-13 (D-31) et les deux taux de T-DEM-09 sur 72 jours (D-30).
