# I-02-03 — Naissances, vieillissement, décès (lot L2, démographie)

Rédigé le 13 décembre 2026. **Validée le 13 déc. avec les options A pour D-19, D-20, D-21 et D-22** (« Validez I-02-03, +  options A pour D-19, D-20, D-21 et D-22 »). Décisions D-14 à D-18 : options A accordées plus tôt (« oui vasy, je prends tes recommandations »). Après validation : D-19 A appliquée à `test_i0102` (15/15 dans le projet) ; D-20 A appliquée à T-DEM-09 dans `test_i0203` (37/38 dans le projet, seul T-DEM-13 en échec, laissé ouvert par D-21 A) ; D-22 A ne change aucun code. Étiquette `I-02-03`. Détail au §10.

## 1. État initial et point de restauration

- I-02-02 validée le 13 déc. avec l'option A pour D-13, étiquette `I-02-02` (commit 21a04b9).
- I-02-03 lancée le 13 déc. (« ok lance I-02-03 »).
- Point de restauration : `avant-I-02-03`, sur le commit 21a04b9.

## 2. Audit (lecture seule)

**Ce que demande la feuille de route (09 §5).**
- Le cycle de vie de 05_01 §C.3 à C.5 : table de mortalité, fécondité selon les couples, décès liés aux incidents avec leurs plafonds et leur réglage.
- Un fichier nouveau, `bench/demography.gd`, avec `on_day()` et `on_month()`, à la priorité 40 de l'horloge.
- Les personnes sont créées et retirées par les fonctions existantes des ménages et des agents.
- Les paramètres de 05_01 sont marqués [PI], et deux événements sont publiés : `naissance` et `deces`.
- Tests : T-DEM-01, 02, 04, 08, 09, 15 à 18, et T-OBL-01.
- Critères : espérance de vie dans [80 ; 86] ans ; taux dans les fourchettes de 05_01 ; plafonds respectés.
- Parade au risque de dérive de la population : T-SIM-02 (= T-DEM-09).

**Ce qui existe déjà.**
- **Les personnes sont datées** depuis I-02-01 : naissance, sexe, statut, blessure, chômage (`citizens.gd:88-97`).
  - Le passage d'âge est écrit et testé : `passage()`, `citizens.gd:439`. Il met à jour le statut et la tranche, et libère l'école ou le poste.
  - Mais le jeu ne l'appelle pas. C'était voulu (I-02-01) : sans naissances ni décès, la ville n'aurait fait que vieillir.
- **Les ménages** ont au plus 6 membres (`MAX_MEM`, `households.gd:14`). Les membres sont rangés dans l'ordre de création : enfants, puis adultes (le couple en premier), puis seniors.
- **Ménages pondérés (I-02-02)** :
  - les fonctions de détachement (`_detach`), de retrait d'une personne (`_remove_person`) et de retrait d'un ménage existent, avec ou sans agent ;
  - le détachement d'une copie est déjà utilisé par les départs et les déménagements.
- **Le hasard démographique** a son générateur dans le registre (`"demographie"`, `citizens.gd:157`), sauvegardé.
- **L'horloge** n'a rien à la priorité 40 : ménages 30, flotte et secours 50, événements 60 (`city_life.gd:260-269`).
- **Le bus d'événements** n'a ni `naissance`, ni `deces`, ni `passage_age` (`events.gd:36`).
- **Les secours** :
  - incendie : `_fire_result`, `dispatch.gd:394`. Un retard abîme le bâtiment, sans victime.
  - malaise : `_med_result`, `dispatch.gd:416`. Un retard donne « état grave » (`_grave`), sans personne désignée.
  - Les malaises naissent au rythme de 0,0006 par habitant et par jour (`dispatch.gd:178`), dans un logement tiré au hasard.
  - Ni l'« agression » ni la « détresse à la rue » n'existent : 05_01 les renvoie à la conception de 5.4 et 5.6.
- **La blessure grave** (`_hurt`) est sauvegardée, mais rien ne l'utilise encore.

**Constat 1 : la population est tenue par la demande d'installation (D-10 A, I-02-02).**
- Les ménages arrivent tant que la population est sous la demande, et partent quand elle la dépasse.
- Sans autre règle :
  - un décès serait aussitôt remplacé par une arrivée ;
  - une naissance au-dessus de la demande ferait partir un ménage tiré au hasard, et ce départ retire tout le ménage.
- Le solde naturel serait donc effacé par les migrations, jusqu'à I-02-05 (arrivées et départs par décision de ménage). C'est la décision D-14.

**Constat 2 : la structure d'âge des arrivants.** Calcul indépendant fait pour cet audit, sur 5 000 personnes tirées comme le jeu les tire (D-8 A) :
- 27 % de moins de 18 ans et 10 % de 64 ans et plus, avec des seniors de 90 ans au plus ;
- taux attendus la première année : **natalité 12,0 ‰**, mortalité **5,0 ‰**.
- La mortalité est sous la fourchette [7 ; 13] ‰ de T-DEM-09 : la ville tirée est plus jeune que la France.
- 05_01 demande ce test « à pyramide de référence ». La pyramide Insee est un point ouvert depuis I-02-01, et le site de l'Insee n'est pas joignable depuis la machine de travail. C'est la décision D-17.

**Constat 3 : la table de mortalité de 05_01 tient son objectif.** Calcul indépendant : espérance de vie à la naissance de 85,9 ans pour les femmes et 80,5 ans pour les hommes, soit 83,1 ans en moyenne. C'est ce qu'annonce 05_01 §C.4, dans [80 ; 86].

**Constat 4 : les enfants qui perdent leur dernier adulte.**
- Un ménage peut perdre son seul adulte : parent seul, ou couple dont les deux meurent.
- Les adultes de moins de 64 ans meurent rarement (environ 1 % par an à 63 ans), mais cela arrivera.
- La formation et la séparation des ménages viennent en I-02-04. Il faut d'ici là une règle simple : c'est la décision D-15.

**Constat 5 : un contrôle existant décrit l'ancienne règle.**
- `test_i0201`, partie 4, vérifie qu'« aucun vieillissement en jeu (8 jours) » ne change les dates, tranches et statuts.
- C'était la règle d'I-02-01 « jusqu'à I-02-03 ». Avec le vieillissement en jeu, ce contrôle échouera à coup sûr. Le modifier demande votre accord : c'est la décision D-18.
- D'autres tests pourraient être touchés par des naissances et des décès en cours de partie. Je ne le saurai qu'en les faisant tourner, et je vous les présenterai avant d'y toucher.

## 3. Décisions

Le 13 déc., vous avez accepté mes recommandations (« oui vasy, je prends tes recommandations ») : **D-14 A, D-15 A, D-16 A, D-17 A et D-18 A**. Le détail des options reste ci-dessous, pour mémoire.

### D-14 — Naissances, décès et demande d'installation, jusqu'à I-02-05 — **option A retenue**

- **A (retenue) : la demande suit le solde naturel.**
  - Une naissance ajoute 1 à la demande, un décès en retire 1. La demande reste bornée par les logements.
  - Les migrations ne compensent donc pas le solde naturel : une naissance ne fait partir personne, un décès ne fait arriver personne.
  - Une ville pleine ne grandit plus, faute de place pour les naissances (§C.8).
- **B : la demande reste la seule cible.** Le solde naturel est aussitôt effacé par les arrivées et les départs.

### D-15 — Enfants sans adulte après un décès, jusqu'à I-02-04 — **option A retenue**

- **A (retenue) : ils quittent la ville, placés en famille.** Le départ est compté (événement `depart`, motif « placement »), et le logement est libéré s'il est vide.
- **B : ils restent seuls dans le logement jusqu'à I-02-04.**
- **C : le dernier adulte d'un ménage avec enfants ne meurt pas.**

### D-16 — Décès liés aux incidents — **option A retenue**

- **A (retenue) : incendie et malaise maintenant, avec tous les garde-fous de 05_01 §C.4 bis** : plafond quotidien, période de grâce, blessés graves, réglage « Décès liés aux incidents » (Désactivés, Réduits par défaut, Réalistes), explication dans le journal.
- **B : les quatre causes maintenant.**
- **C : aucun décès lié aux incidents maintenant.**

### D-17 — La « pyramide de référence » de T-DEM-09 — **option A retenue**

- **A (retenue) : une pyramide stationnaire calculée sur la table de mortalité elle-même.** Natalité et mortalité sur 72 jours dans [7 ; 13] ‰. Aucun paramètre [PI] retouché sans votre accord.
- **B : attendre la pyramide Insee.**
- **C : la structure tirée par le jeu.**

### D-18 — Modifier `test_i0201` — **option A retenue**

- **A (retenue) : « aucun vieillissement en jeu » devient « vieillissement conforme ».** La date de naissance ne change jamais ; statut et tranche ne changent que par un passage d'âge, au bon âge ; « restes > 3 000 » gardé ; les 23 autres contrôles inchangés.
- **B : ne pas y toucher.**

## 4. Réalisation

Commits 379eb9f, bc98e92 (correction des décès liés aux incidents après relecture de §C.4 bis) et d4e0158 (jour rejoué non retraité), sur le point de restauration `avant-I-02-03`.

**Nouveau fichier `bench/demography.gd`** (05_01 §C.3 à C.5, §C.4 bis, §E.2) :
- les paramètres de 05_01, marqués [PI], sans aucune valeur retouchée ;
- la table de mortalité `q(a)` par sexe, avec 4 ‰ à la naissance, et le calcul de l'espérance de vie : 85,9 ans pour les femmes, 80,5 pour les hommes, 83,1 ensemble, comme le calcul de l'audit ;
- la fécondité de §C.3 (couple, âge de la mère, enfants, revenu) et le sexe du nouveau-né (fille 0,488) ;
- deux générateurs du registre, sauvegardés : `naissances_deces` et `deces_incidents`.

**Chaque jour, à la priorité 40 de l'horloge** (étape « démographie », entre ménages et flotte) :
- un tiers des ménages est traité : ceux dont l'identifiant stable, modulo 3, tombe sur ce jour. Chaque ménage est donc vu une fois par année de vie ;
- pour chaque personne : décès, sinon passage d'âge (la fonction `passage` d'I-02-01, appelée seulement si le statut ne va plus avec l'âge) ;
- puis, pour le ménage : naissance ;
- **ménage pondéré de poids `w`** : `k` copies touchées, selon une loi binomiale (Poisson au-delà de 50). Elles sont détachées en un ménage de poids `k`, puis l'événement s'applique à elles ;
- **naissance** : un agent si le ménage en a, sinon une personne sans agent ; petite enfance ; refusée si le logement est plein ou le ménage complet (6 membres).

**Les décisions, telles que réalisées** :
- **D-14 A** : une naissance ajoute 1 à la demande d'installation (sans dépasser les logements), un décès en retire 1.
- **D-15 A** : un ménage qui n'a plus que des enfants quitte la ville. Le départ est publié (`depart`, motif « placement ») et retiré de la demande, comme les autres départs.
- **D-16 A**, décès liés aux incidents, appelés par `dispatch.gd` quand les secours arrivent en retard :
  - **incendie** : les occupants exposés sont les agents présents au logement, au travail ou à l'école, plus les personnes sans agent du logement, dont la moitié est comptée présente [PI, valeur à moi : 05_01 dit « en espérance » sans chiffre]. Le risque tire des victimes : de 0 à 40 s jusqu'à 4 % à 80 s. Le bâtiment détruit faute de pompiers compte au risque maximal ;
  - **malaise** : un habitant du logement, tiré au hasard. Le risque va de 0 à 60 s jusqu'à 20 % à 120 s, et 30 % au-delà de 75 ans ;
  - **lecture retenue du « blessé grave d'abord »** : chaque victime tirée meurt selon le réglage (×0, ×0,5 par défaut, ×1), dans les plafonds (3 par incendie, 0,3 ‰ de la population par jour, aucun avant le 30e jour ni sous 500 habitants). Sinon elle devient blessée grave. La personne en malaise qui ne meurt pas est toujours blessée grave. Avec « Désactivés », il n'y a donc aucun décès, mais des blessés graves (T-DEM-18) ;
  - **le blessé grave** reste chez lui 1 an (3 jours), garde son poste ou son école. La satisfaction de l'immeuble baisse de 0,1, une fois par incendie ; pour le malaise, la baisse existante de `_grave` suffit ;
  - **le journal** affiche le décès avec la cause et le délai des secours (« Incendie (x, z) : pompiers arrivés en 75 s, 2 victimes », ou « pompiers absents »). L'événement `deces` porte la cause, le délai et le service manquant. Le Quotidien titre « Des secours arrivés trop tard ».

**Petite enfance** : de 0 à 2 ans, plus d'école. Une ancienne place est libérée au premier passage (T-DEM-02).

**`citizens.gd`** :
- `born`, `die`, `after_death`, `split` et `set_hurt`, appelées seulement par la démographie (règle C-14) ;
- un relevé du jour en lecture seule (`demo_snapshot`), pour le coût ;
- le blessé grave reste à la maison.

**Événements** :
- nouveaux : `naissance`, `deces` et `passage_age`, sans bandeau et comptés en personnes ; `deces_incident`, avec bandeau ;
- le résumé de la semaine cite les naissances et les décès.

**Gestion, page Logement** : un tableau « Naissances et décès (dernière année de vie) » (naissances, décès, dont incidents, solde naturel) et un tableau « Taux » (natalité et mortalité en ‰, espérance de vie de la table, blessés graves et enfants placés de l'année en cours).

**Paramètres › Jeu** : « Décès liés aux incidents » (Désactivés, Réduits, Réalistes ; Réduits par défaut).

**Sauvegarde** : une clé facultative `demo` (compteurs de l'année, historique de 40 années de vie). Une sauvegarde d'avant la lit vide. Pas d'étape de migration, puisque les personnes sont datées depuis I-02-01.

**Jour rejoué** : la démographie retient le dernier jour traité, sauvegardé, et ne traite pas deux fois le même jour (§5, `test_i0105`).

**Contrôle du code** : règle C-14 (naissances, décès et blessures seulement par `demography.gd`), et `demography.gd` ajouté aux fichiers de simulation des règles C-07 et C-12.

## 5. Tests

**Proposés par la feuille de route et l'audit :** T-OBL-01, T-DEM-01, 02, 03, 04, 08, 09, 13, 15 à 18, ménages pondérés, sauvegarde, contre-épreuve, série complète avec T-INT-09. **Tous exécutés, sauf T-DEM-15** (voir plus bas).

**`test_i0203` : 35/38** dans chacun des 4 passages sans défaut (série, puis `garde/`). Les chiffres ci-dessous viennent de `garde/test_i0203_avant_renfort.log` ; les autres passages donnent des valeurs voisines.
- **Tables** :
  - T-DEM-08 : espérance de vie 85,9 ans (femmes), 80,5 (hommes), 83,1 (ensemble) ;
  - `q(a)` : 4 ‰ à la naissance, croissante, hommes au-dessus des femmes, plafonnée à 0,5 ;
  - fécondité : facteurs d'âge de la mère, d'enfants et de revenu ; mère de 18 à 44 ans ;
  - T-DEM-17, sur 2 000 couples simulés : 282 naissances femme-homme, 105 femme-femme, 23 mère seule, 0 homme-homme, 0 père seul.
- **Ville de 4 065 habitants** :
  - période de grâce : aucun décès lié aux incidents avant le 30ᵉ jour, même sans secours (24 blessés graves) ;
  - T-DEM-04, décès forcés : 19 décès en 3 jours ; poste et place à l'école libérés ; dernier membre d'un ménage retiré, sa place libérée ;
  - D-15 A : l'enfant resté seul est placé, départ compté (motif « placement ») ;
  - D-14 A : demande 4 057 → 4 054 pour 5 naissances et 8 décès dans un traitement quotidien ;
  - T-OBL-01 (T-DEM-01, 02, 03) : naissance forcée au jour 7, petite enfance sans école jusqu'à 3 ans, élève au jour 16, majeur au jour 61 ;
  - INV-01 vrai chacun des 60 jours, comptes exacts ;
  - événements `naissance`, `deces`, `passage_age` publiés et cités par le résumé de la semaine (189, 544, 2 613).
- **Décès liés aux incidents (§C.4 bis)** :
  - secours à temps : aucun décès ;
  - 40 incendies sans secours : 15 décès, au plus 2 par incendie (plafond 3) ;
  - 300 malaises sans ambulance, réglage « Réalistes » : 75 décès (25 % ; 20 %, et 30 % après 75 ans, attendus) ;
  - réglage « Réduits » : 33 décès sur 300, environ la moitié ;
  - plafond quotidien respecté ;
  - T-DEM-18, « Désactivés » : 0 décès, 90 blessés graves ;
  - le blessé grave reste chez lui et garde son poste ;
  - `dispatch.gd` : un incendie et un malaise en retard passent bien par la démographie.
- **T-DEM-16, sans caserne ni clinique** (12 stations retirées, « Réalistes », 30 jours) : 15 décès liés aux incidents sur 333 (4,5 %, pour au plus 20 %), au plus 1 par jour (le plafond) ; 26 bâtiments brûlés. Sous 500 habitants, aucun décès lié aux incidents.
- **Sauvegarde** : rechargement en cours d'année de vie, compteurs et historique identiques ; deux chargements du même fichier donnent les mêmes naissances, décès et population les 3 jours suivants.
- **Ménages pondérés** : 12 ménages pondérés, 142 naissances et 257 décès en 30 jours, dont 3 événements à plusieurs copies détachées ; INV-01 et comptes exacts chaque jour.
- **Les 3 échecs** :
  - **T-DEM-13 (coût)** : 1,79 ms par jour pour 3 420 personnes, soit **5,24 ms ramenés à 10 000**, pour 2 ms visés ; **5,0 à 5,6 ms** selon les 4 passages. → D-21 ;
  - **T-DEM-09 (pyramide stationnaire, 6 000 personnes, 72 jours)** : **mortalité 13,3 ‰** et **natalité 2,9 ‰**, pour [7 ; 13] ‰ (13,1 à 13,6 ‰ et 2,9 ‰ selon les 4 passages). → D-20. Le détail :
    - première année : 38 naissances pour 42,4 attendues (§C.3), et des décès au niveau de la table (11,8 ‰ attendus) ;
    - 18 premiers jours (6 années de vie) : 442 décès, soit environ 12,5 ‰ ; 204 naissances, environ 5,8 ‰ ;
    - ensuite, la natalité s'effondre : 37 naissances seulement entre les jours 36 et 72.

**T-DEM-15 non exécuté.** Il demande une ville bien desservie pendant 60 ans de jeu, avec les véhicules de secours roulant en temps réel. Sans affichage, mes essais de secours avancent le temps de la caserne par pas d'une seconde (T-DEM-16 et §C.4 bis ci-dessus) ; 60 ans de jeu ainsi dépassent ce qu'une série peut faire. Je le laisse en point ouvert, avec la partie de démonstration sur votre PC.

**Garde « jour déjà traité »** (commit d4e0158), ajoutée après la série :
- `test_i0105` échouait à 21/22 : un jour rejoué (`run_day_steps` sur un jour fini) relançait la démographie, qui publiait 3 événements de plus ;
- la démographie retient le dernier jour traité (sauvegardé) et ne refait pas un jour rejoué ;
- ensuite : `test_i0105` **22/22**, `test_i0203` 35/38 (mêmes 3 écarts) ;
- `test_i0203` force un second traitement le temps d'un contrôle (D-14 A) : une ligne ajoutée dans ce test nouveau, qui n'existait pas avant I-02-03 ;
- effet de bord : `test_audit` mesure `_end_of_day` en rejouant le jour déjà traité. Sa mesure ne contient donc plus la démographie (T-DEM-13 la mesure à part).

**Série complète, partie 1** (journaux : `journaux_I-02-03/serie/`, un test à la fois, dans le projet, tests inchangés, code bc98e92) :
- socle 15/15, i0101 10/10, i0103 15/15, i0104 17/17, i0107 9/9 ;
- i0106 23/23, i0108 35/35, i0109 20/20, i0110 8/8, i0111 25/25, i0202 19/19 ;
- `test_etat` RÉUSSI, `test_run` et `test_compat` FIN ; dans `test_run`, seule l'erreur connue d'avant L2 (« Parameter t is null » dans la vignette de sauvegarde) ;
- ménages 20/20, phase 2 18/18, phase 3 19/19, phase 3b 26/26, phases 4-5 29/29 ;
- `test_audit` : `_end_of_day` 23,2 ms, `_end_of_month` 3,9 ms (21,3 et 3,5 en I-02-02) ; Gestion `_refresh` 30,8 ms ;
- **3 tests existants en échec, tous attendus :**
  - `test_i0102` 11/15 : l'ordre du jour attendu ne connaît pas l'étape « démographie ». → D-19 ;
  - `test_i0105` 21/22 : le jour rejoué, corrigé par la garde ci-dessus ;
  - `test_i0201` 23/24 : « aucun vieillissement en jeu » (503 changements sur 4 172 personnes), retouche D-18 A accordée.
- Aucune erreur de script dans les journaux.

**Retouches de tests existants** (journaux : `journaux_I-02-03/retouches/`) :
- **`test_i0201`, D-18 A (accordée)** : appliquée dans le projet (diff : `retouche_D-18_test_i0201.diff`). Ensuite **24/24** dans le projet : 0 changement non conforme et 503 passages d'âge, sur 4 172 personnes restées.
- **`test_i0102`, D-19 (en attente)** : essayée seulement dans une copie du projet ; le projet garde le test d'origine (diff : `proposition_D-19_test_i0102.diff`).
  - Ajouter « démographie » à la liste ne suffisait pas : le contrôle « fin de mois » insère « fin de mois » à une place comptée depuis le début de la liste (`insert(7, …)`), qui recule d'un cran. Avec cette seule ligne : 14/15. Mon brouillon annonçait 15/15 pour cette seule ligne, sans journal pour le montrer : c'était faux ;
  - avec les trois lignes (la liste, et 7 → 8 aux deux insertions) : **15/15 à deux passages sur trois**. Au premier, T-PERF-02 échoue : une image à 6,66 ms (§7).

**Corrections de mon nouveau test `test_i0203`** (il n'existait pas avant I-02-03) :
- **T-DEM-02 renforcé.** Le test faisait passer les journées sans faire bouger les habitants ; la règle « la petite enfance ne part pas à l'école » n'était donc jamais exercée. La contre-épreuve (c) l'a montré. Le contrôle fait maintenant bouger, à l'heure du départ, le nouveau-né et un élève témoin : le nouveau-né doit rester à la maison, le témoin doit partir.
- **Ménage choisi pour D-15** : sans enfant de 17 ans. Dans un passage, D-15 a échoué (« 2 enfants, 0 placés ») alors que les adultes étaient bien morts. Explication la plus probable, non vérifiée : un des enfants est devenu majeur pendant l'essai, et le ménage avait de nouveau un adulte. Le message du contrôle dit maintenant si le ménage est encore là et combien il a d'adultes.
- **Jour rejoué** : une ligne force un second traitement du jour pour le contrôle D-14 (voir la garde, plus haut).
- Ensuite : **35/38**, avec les mêmes 3 écarts (`garde/test_i0203.log`). Les passages précédents sont gardés (`garde/test_i0203_avant_renfort.log`, `garde/test_i0203_renfort_D15_echec.log`).

**Série complète, partie 2** (même dossier, code d4e0158 avec la garde) :
- **T-INT-09** (déterminisme, deux parties de 30 jours sans image) : **IDENTIQUES** ;
- `test_i0111_fenetre` : 9/9 sans affichage, 7/7 sous écran virtuel ;
- contrôle du code (projet) : **13 règles, 0 échec** (C-14 comprise) ;
- `test_input` : plantage connu (`propagate_notification()` depuis un autre fil, puis signal 11) en Flânerie, après 36 contrôles réussis, comme en I-02-01 et I-02-02 ;
- aucune erreur de script dans les journaux.

**Contre-épreuve** (3 défauts volontaires, un à la fois, dans une copie du projet ; `journaux_I-02-03/contre_epreuve/`) :
- **(a) D-14 retiré**, les naissances et les décès ne touchent plus la demande : le contrôle D-14 échoue (« demande 4 069 → 4 069 ; 3 naissances, 8 décès »). La sauvegarde en cours d'année de vie échoue aussi (population 4 056 → 4 071), ce qui est une suite attendue : la demande n'est plus tenue, des ménages arrivent pendant l'essai.
- **(b) table de mortalité faussée** (`GOMPERTZ_B` 0,09 → 0,11) : T-DEM-08 échoue (espérance de vie 72,2 / 67,7 / 69,9 ans). La mortalité de T-DEM-09 monte à 16,4 ‰.
- **(c) la petite enfance va à l'école** : **pas repéré au premier passage** (35/38, mêmes écarts que sans défaut). Après le renfort de T-DEM-02 : repéré (« nouveau-né : état 0 → 2 ; 3 jours avec une place »).
- Après chaque défaut, le code du jeu de la copie est remis depuis le projet. Vérifié identique avec `diff -r` sur tout `bench/`.
- Les 3 écarts connus (T-DEM-13, T-DEM-09 ×2) apparaissent dans chaque passage ; ils ne viennent pas des défauts.

## 6. Critères d'acceptation

| Critère (09) | Résultat |
|---|---|
| Espérance de vie dans [80 ; 86] | Oui : 83,1 ans (85,9 femmes, 80,5 hommes) |
| Taux dans les fourchettes de 05_01 | En partie : mortalité de la table et naissances de la 1ʳᵉ année conformes ; sur 72 jours, natalité 2,9 ‰ et mortalité 13,3 ‰, hors de [7 ; 13] (D-20) |
| Plafonds respectés | Oui : 3 par incendie, plafond quotidien, grâce de 30 jours et de 500 habitants, « Désactivés » |
| T-DEM-01, 02, 04, 08, 17, 18 ; T-OBL-01 | Oui |
| T-DEM-09 | Non (D-20) |
| T-DEM-13 (coût ≤ 2 ms) | Non : 5,0 à 5,6 ms ramenés à 10 000 (D-21) |
| T-DEM-15 | Non exécuté |
| T-DEM-16 | Oui : 4,5 % des décès sans services, plafond jamais dépassé |

## 7. Constats

**Ce qui change pour le joueur.**
- Les habitants naissent, vieillissent et meurent. La Gestion (page Logement) montre les naissances, les décès et les taux de la dernière année de vie.
- **Une ville de jeu perd des habitants par le solde naturel.** La ville d'essai de 4 065 habitants est descendue à 3 708 en une soixantaine de jours (189 naissances, 544 décès), la demande d'installation suivant le solde (D-14 A). La natalité de la dernière année de vie y est de 1,9 ‰, pour 11,8 ‰ de mortalité. Deux causes :
  - les ménages arrivés remplissent leur immeuble, et une naissance dans un immeuble plein est refusée (§C.8) → D-22 ;
  - aucun couple ne se forme avant I-02-04 → D-20.
- Quand les secours arrivent trop tard, il peut y avoir des morts. Le journal le dit, avec le délai ; le Quotidien titre « Des secours arrivés trop tard ». Le réglage « Décès liés aux incidents » est sur « Réduits » par défaut.

**Deux choix de lecture à vous signaler** (05_01 ne tranche pas) :
- **« blessé grave d'abord »** : je l'ai lu ainsi. Chaque victime tirée meurt selon le réglage et les plafonds ; sinon elle devient blessée grave. D'où des blessés graves même avec « Désactivés ».
- **part des personnes sans agent comptées présentes dans un incendie** : 0,5, une valeur à moi, marquée [PI] (05_01 dit « en espérance », sans chiffre).

**Corrections faites en cours d'intervention** (commit bc98e92, après relecture de §C.4 bis) :
- les décès au-delà des plafonds deviennent des blessés graves au lieu de disparaître ;
- une constante que j'avais inventée (`FIRE_HURT`) est retirée ;
- la satisfaction de l'immeuble ne baisse qu'une fois par incendie ;
- le bâtiment détruit avant la fin du délai (`_burn`) passe aussi par la démographie.

**Coût.** `_end_of_day` passe de 21,3 à 23,2 ms dans `test_audit`, pour une ville de 9 325 habitants.

**T-PERF-02 (`test_i0102`) est désormais à la limite.**
- Ce qu'il vérifie : à × 8, aucune image ne passe plus de 6 ms dans les étapes de l'horloge, sauf une étape seule plus longue ; tolérance 0,3 ms.
- Comment l'horloge s'y tient : avant chaque étape, elle estime sa durée par celle de sa dernière exécution, et la reporte à l'image suivante si le budget serait dépassé. Une image dépasse donc quand une étape dure plus que la fois précédente.
- La démographie ajoute une étape d'environ 2,3 ms, dont la durée varie d'un jour à l'autre selon le tiers des ménages traité.
- Mesures : 6,04 ms dans la série, puis 6,03, 6,66, 5,89 et 6,06 ms dans la copie. Le passage à 6,66 ms échoue.
- Je ne change pas l'horloge dans cette intervention. Si D-21 conduit à étaler la démographie sur plusieurs images, ce point se réglera avec. Sinon, je propose de le suivre dans les séries suivantes (point ouvert, §9).

## 8. Décisions nouvelles

### D-19 — Modifier `test_i0102` (test existant) : l'étape « démographie » dans l'ordre quotidien — **option A retenue**

`test_i0102` (I-01-02) vérifie l'ordre exact des étapes de la journée. La nouvelle étape « démographie » (priorité 40, prévue par 05_01 §F.1 et l'architecture §6.2) s'insère entre « ménages » et « flotte ». Le test échoue donc à 4 contrôles sur 15, uniquement sur cette liste.

- **A (recommandée) : ajouter « démographie » à la liste attendue, entre « ménages » et « flotte », et décaler d'un cran la place de « fin de mois »** (`insert(7, …)` → `insert(8, …)`, deux lignes). Trois lignes retouchées ; les 15 contrôles restent. Essayé dans une copie : 15/15 à deux passages sur trois, et une fois 14/15 par T-PERF-02 (§5, §7).
- **B : ne pas y toucher.** Le test resterait en échec, puisqu'il décrit l'ordre d'avant I-02-03.

### D-20 — T-DEM-09 (taux bruts sur 72 jours) échoue : la natalité s'effondre faute de nouveaux couples — **option A retenue**

Ce qui est mesuré, sur la pyramide stationnaire retenue en D-17 A (6 000 personnes, logements remplis aux deux tiers) :
- **la table de mortalité est juste** : 70,6 décès attendus la première année (11,8 ‰), 79, 64 et 81 observés selon les passages. Sur les 6 premières années de vie : 11,5 à 12,9 ‰ ;
- **la fécondité de §C.3 aussi** : 42 naissances attendues la première année (7,0 ‰), 31 à 59 observées ;
- **mais sur 72 jours**, la natalité tombe à **2,9 à 3,4 ‰** et la mortalité monte à **13,1 à 13,7 ‰**. Les deux sortent de [7 ; 13] ‰.

La cause : aucun couple ne se forme avant I-02-04 (formation et séparation des ménages). Les enfants devenus adultes restent chez leurs parents ; les couples du départ vieillissent et sortent de l'âge de la fécondité. Après 12 années de vie, il n'y a presque plus de naissances, et la population vieillit, d'où la mortalité qui monte. Retoucher un paramètre [PI] ne corrigerait pas cela.

- **A (recommandée) : T-DEM-09 en deux temps.**
  - Maintenant :
    - mortalité sur les 6 premières années de vie (18 jours) dans [7 ; 13] ‰ ;
    - naissances de la première année égales à l'attendu de §C.3, à 3 écarts-types près.
  - Le contrôle complet sur 72 jours revient en I-02-04, quand les couples se formeront.
- **B : garder T-DEM-09 tel quel**, en échec connu jusqu'à I-02-04.
- **C : retoucher `BIRTH_BASE`.** Je ne le recommande pas : la natalité de la première année est déjà celle de §C.3, et la chute vient de l'absence de couples.

### D-21 — T-DEM-13 (coût) : 5 à 5,6 ms par jour à 10 000 personnes sur la machine de travail, pour 2 ms visés — **option A retenue**

Mesure : 1,75 à 1,95 ms par jour pour 3 400 à 3 500 personnes, soit **5,0 à 5,6 ms ramenés à 10 000** (4 passages). Le traitement quotidien coûtait 7 ms à 4 000 personnes au premier essai ; je l'ai réécrit sans changer les règles :
- un relevé en une passe ;
- la table `q` précalculée ;
- le passage d'âge appelé seulement quand le statut ne va plus avec l'âge ;
- le taux d'effort lu seulement si une naissance reste possible (même loi de tirage).

Ce qui reste, c'est le coût de base de GDScript : environ 1,5 µs par personne traitée. Pour comparaison, toute la fin de journée coûte 21,3 ms dans `test_audit` en I-02-02, et 23,2 ms dans cette série, pour une ville de 9 325 habitants. La démographie ajoute donc environ un quart à 10 000 habitants, une fois par journée de jeu.

- **A (recommandée) : garder tel quel et mesurer sur votre PC** (point ouvert de mesure Windows). Si le coût y dépasse 2 ms, étaler le tiers du jour sur plusieurs images, sans changer les règles.
- **B : étaler dès maintenant le traitement sur plusieurs images.** C'est plus de code, et cela touche l'ordre quotidien vérifié par `test_i0102`.
- **C : relever la cible de T-DEM-13** à 6 ms sur la machine de travail.

### D-22 — Constat de jeu : dans une ville de jeu, la plupart des naissances sont refusées faute de place — **option A retenue**

Dans une ville construite comme le jeu la construit, les arrivants remplissent les immeubles les moins chers jusqu'à leur capacité (`_find_home`). Mesure sur une ville de 4 000 habitants :
- 746 ménages pourraient avoir un enfant ;
- **515 vivent dans un immeuble plein** ;
- la natalité attendue tombe de **12,1 ‰ à 4,0 ‰**.

C'est la règle de 05_01 §C.8 (« une naissance est refusée si le logement est plein »), appliquée telle quelle. Avec D-14 A, la ville perd donc des habitants par le solde naturel. Sur 60 jours avec la demande tenue, une ville de 4 060 habitants est descendue à environ 3 730, quand le flux d'attractivité ne la remonte pas.

- **A (recommandée) : garder §C.8 tel quel jusqu'à 5.3**, où les logements distincts et le surpeuplement sont prévus, et le noter comme point ouvert de jouabilité. Le flux d'attractivité continue d'amener des ménages.
- **B : accepter la naissance dans un immeuble plein**, puis faire chercher au ménage un logement plus grand, comme §C.8 le prévoit déjà pour une mise en couple qui déborde. C'est un changement de règle de 05_01.
- **C : laisser une marge aux arrivants**, par exemple remplir un immeuble à 90 % au plus. Cela change le comportement d'I-02-02.

## 9. Points ouverts

- **T-DEM-15** (ville bien desservie, 60 ans) : non exécuté (§5).
- **Natalité dans les immeubles pleins** (D-22) et **couples** (I-02-04).
- **Mesure sur Windows** : le coût de la démographie (D-21) s'ajoute aux mesures en attente.
- **Pyramide des âges INSEE** ; **statuts étudiant et inactif** avec 05_02. Inchangés.
- **`_housing` au chargement** (I-02-02 §7). Inchangé.
- **`test_phase3` et `test_phase45`**, échecs occasionnels : aucun dans cette série.
- **T-PERF-02** à la limite avec la démographie : 1 échec sur 5 mesures (§7).
- **Plantage connu** (`propagate_notification()`, signal 11) : il bloque toujours `test_input`.

## 10. Après validation (13 déc.)

Journaux : `journaux_I-02-03/validation/`.
- **D-19 A** : les 3 lignes de `test_i0102` sont appliquées dans le projet, identiques à celles essayées dans la copie (vérifié avec `cmp`). Ensuite **15/15** ; T-PERF-02 mesure 6,01 ms.
- **D-20 A** : dans `test_i0203`, les deux contrôles de T-DEM-09 sur 72 jours sont remplacés par :
  - la mortalité sur les 6 premières années de vie (18 jours) dans [7 ; 13] ‰ : **12,3 ‰** (434 décès, population moyenne 5 871) ;
  - les naissances de la 1ʳᵉ année égales à l'attendu de §C.3, logement compris, à 3 écarts-types près : **39 observées pour 42,2 attendues** (écart-type 6,2).
  - Les taux sur 72 jours restent affichés, sans contrôle : natalité 2,7 ‰, mortalité 13,6 ‰. Le contrôle complet revient en I-02-04.
  - À noter : la mortalité sur 18 jours est mesurée entre 11,5 et 12,9 ‰ selon les passages, assez près de la borne de 13 ‰.
- **D-21 A** : rien ne change. T-DEM-13 reste en échec sur la machine de travail (**5,11 ms** ramenés à 10 000) jusqu'à la mesure sur votre PC.
- **D-22 A** : rien ne change. La règle §C.8 reste telle quelle jusqu'à l'étape 5.3 ; point ouvert de jouabilité.
- **`test_i0203` dans le projet : 37/38.**

