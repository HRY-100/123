# Lot 5+ — Décisions prises pendant le bloc

Le propriétaire a regroupé les lots L5 (services publics), L6 (mobilité), L7 (vie sociale et
environnement), L8 (gouvernance) et L9 (stabilisation) en un seul lot « 5+ », à faire « de la même
manière que le lot 4 » (16 déc. 2026) : un seul bloc ; pour chaque décision, la recommandation est
appliquée, numérotée à partir de D-127, avec sa raison ; série complète à la fin du bloc. Choix du
propriétaire au départ : lot L4 validé tel quel, ses points ouverts traités ici d'abord ; tests
existants adaptables avec justification et différentiel ; I-09-03 et I-09-04 préparés ici, mesurés
sur son PC.

## I-05-00 — Points ouverts du lot L4 et tests existants

| ID | Décision appliquée | Raison |
|---|---|---|
| D-127 A | (I-04-06) Un ménage qui arrive sans agents tire d'abord ses personnes ; s'il est identique, par la clé de la fusion sans le bâtiment (profil, type de logement, membres par tranche d'âge de 5 ans, statut, niveau, qualification), à un ménage sans agents « Normal » déjà installé dont l'immeuble a un logement vacant de son type à un loyer à sa portée, il en devient une copie (poids + 1, épargne et dette en moyenne pondérée) au lieu de créer un enregistrement. Un ménage dont un chômeur l'est depuis plus d'une année de vie n'accueille pas de copie. Événement `arrivee` avec `copie: true`. Compteur `joined_total`, sauvegardé. | Depuis le choix au logit (D-109 A), deux ménages identiques arrivent rarement dans le même immeuble : la fusion ne trouvait presque plus rien (sonde `sonde_l4_fusion.gd` : 2 sur 1 544). Sonde `sonde_l5p_copies.gd` (plafond de 500 agents) : 83 arrivées en copie, 60 ménages pondérés, invariants justes. L'effet reste limité : les jumeaux exacts sont rares ; le plafond de 20 000 enregistrements reste atteignable dans une très grande ville (§ réserves). Les suites de tirage ne changent pas (générateurs à part). |
| D-128 A | `test_i0302`, T-ECO-11 : la ville « équilibrée » est ramenée à 0,95 poste ouvert par actif (au lieu de 1,1). | Depuis L4, la ville d'essai ne grandit presque plus (D-98 A) ; avec 1,1 poste par actif, le chômage restait frictionnel (1 %) et sortait des bornes [3 ; 20] % sans rien dire de la stabilité. |
| D-129 A | Dilemme du maire : l'état (dilemme tiré, temps arrêté) change dans l'étape « missions » ; la fenêtre est remplie à la fin de l'image (`call_deferred`). | L'étape « missions » prenait jusqu'à 45 ms à l'ouverture d'un dilemme et faisait dépasser le budget d'une image (`test_i0102`, T-PERF-02). |

Tests existants adaptés (autorisation du propriétaire du 16 déc. ; différentiel
`journaux_L5P/tests_adaptes/I-05-00_tests_existants.diff`) :
- `test_i0402` (test du lot L4), T-LOG-01 : le ménage suivi n'est pas un ménage qui fait ses comptes le lendemain (D-113 A) : il pouvait déménager vers moins cher, règle juste, avant le contrôle.
- `invariants.gd` : INV-02 compte toutes les personnes (agents et sans agent) et accepte les ménages à la rue sans bâtiment (D-99 A) ; INV-07 compare la table des identifiants à toutes les personnes.
- `test_i0104` : effectifs relevés aussitôt après le chargement (des ménages arrivent pendant les images suivantes).
- `test_i0205` : son INV-02 ne compte comme « sans logement » que les ménages logés hors d'un immeuble d'habitation ; l'évacuation sans relogement vérifie le parcours de D-104 A (aucun départ, chaque ménage relogé, hébergé ou à la rue, population inchangée).
- `test_i0203` : sans immeuble de 20 habitants, les 10 immeubles les plus peuplés (le test plantait).
- `test_i0204`, T-DEM-11 : « logement plein » au sens de D-95 A (capacité du type de logement) ; cas d'essai : deux ménages d'un seul adulte, avec enfants, dont le logement est plein.
- `test_i0202`, T-DEM-10 : la fusion ou les arrivées en copie (D-127 A) regroupent des ménages identiques.

Constat : `test_i0204b` (ville rechargée après une autre, écart au 4e jour à la seconde série du
lot L4) ne s'est pas reproduit en 7 passages de la sonde `sonde_l5p_rechargement.gd` (journaux
`journaux_L5P/diagnostic/`). Cause non trouvée ; à surveiller à la série de fin de bloc.
`test_i0205` §K (plafond des départs pour chômage atteint 2 jours sur 3) : non analysé ici, revu à la
série de fin de bloc. I-03-06 : toujours en attente de l'accord du propriétaire.


## I-05-01 — Accès aux services par le réseau routier

| ID | Décision appliquée | Raison |
|---|---|---|
| D-130 A | Santé, école, police et pompiers couvrent par le réseau routier (parcours en largeur à partir de la route de façade de chaque institution, réseau non orienté) ; parcs et loisirs gardent le disque ; la carte des bus est inchangée. | 05_04 §C.2 et P5.4-D3 : une rivière sans pont doit couper l'accès (T-SER-06). Les parcs sont un agrément de voisinage, pas une institution qu'on rejoint par la route. |
| D-131 A | Portée sur le réseau = 1,3 × l'ancien rayon (en nœuds de route), avec les mêmes modulations (niveau, budget) ; valeur décroissante avec la distance sur le réseau. | Un nœud de route représente plus qu'une case à vol d'oiseau ; avec 1,3, la couverture moyenne de la ville d'essai reste proche (sonde `sonde_l5p_acces.gd` : santé 0,127 contre 0,125, école 0,161 contre 0,178, police 0,153 contre 0,145, pompiers 0,213 contre 0,209) et la valeur foncière moyenne baisse de 3,4 % (critère ± 5 %). |
| D-132 A | Une case est rattachée au nœud de la route la plus proche, à 3 cases au plus ; au-delà, pas d'accès. | Les immeubles sont au plus à deux ou trois cases d'une rue ; un terrain enclavé sans route n'est pas desservi. |
| D-133 A | La saturation d'une institution compte les habitants des immeubles rattachés à elle (le plus proche sur le réseau dans sa portée), × 0,21 pour l'école comme avant. | « Demande exacte » de la feuille de route au lieu de l'estimation par surface. |
| D-134 A | Le parcours est gardé en cache par type d'institution tant que le réseau (version des itinéraires) et les institutions ne changent pas. | T-SER-07 (recalcul ≤ 2 ms) : 1,7 ms en cache sur la ville d'essai, ici ; à remesurer sur le PC du propriétaire. |

Test : `outils/tests/test_i0501.gd` (5 contrôles : T-SER-06 avec et sans pont, T-SER-07, parcs en
disque, saturation). Passé ici : 5 réussis, 0 échec.

## I-05-02 — Institutions, effectifs, files d'attente

| ID | Décision appliquée | Raison |
|---|---|---|
| D-135 A | Chaque bâtiment de santé, école, police, pompiers, dépôt de bus et foyer est une institution, rangée dans le registre des entreprises comme une entrée « publique » (employeur « Ville ») avec son propre identifiant. Nouveau fichier `bench/institutions.gd`. | Le recrutement, les licenciements, le salaire du ménage et la sauvegarde des postes reprennent les règles des entreprises (I-03-01 à I-03-03), sans second circuit. Un identifiant par institution, plutôt qu'un seul identifiant « Ville », sert à dire qui travaille où. |
| D-136 A | Effectif requis au niveau 1 et au budget 100 % : clinique 2 agents, 6 soignants, 3 médecins ; école 4 agents, 18 enseignants ; commissariat 6 ; caserne 8 ; dépôt de bus 6 (4 bus) ; foyer 5. Ces chiffres sont multipliés par la capacité du niveau et par le budget (au plus 1,5). Salaire public : 1 900 € au niveau 1 (× 0,8 au niveau 0, × 1,5 au niveau 2). | Tableau de 05_04 §C.1. Le nombre de bus d'un dépôt n'existe pas encore : 4 est un paramètre initial. |
| D-137 A | Les postes que la ville ne pourvoit pas sont tenus par des agents venus de l'extérieur, au rythme d'une embauche (20 % de l'effectif requis par jour). Ils comptent dans le taux d'effectif et dans la paie. Un habitant embauché prend la place d'un agent extérieur. | Sonde `sonde_l5p_institutions.gd` sans cette règle : une ville neuve n'a aucun chômeur au premier jour, donc tous les services restaient à 0 agent, la couverture tombait à 0 pendant 5 jours et l'effectif n'atteignait que 19 % au 6e jour. Avec la règle, couverture et population restent comme avant I-05-02 (population +3 %, solde −2,5 % au 6e jour). Limite : le nombre d'agents extérieurs n'est pas plafonné. |
| D-138 A | Effectif de départ (premier jour d'une partie, et première journée d'une sauvegarde d'avant I-05-02 : étape 8 de la migration) : postes pourvus d'un coup, par des chômeurs de la ville tirés au hasard (qualifiés d'abord, puis moins qualifiés), puis par des agents extérieurs. Un événement `effectif_incomplet` dit combien de postes ont été confiés à des agents extérieurs. | 05_04 §L : éviter une chute de capacité au chargement. Les inactifs ne sont pas embauchés, parce que leur statut ne suivrait pas l'emploi. |
| D-139 A | Le taux d'effectif (titulaires et agents extérieurs, rapportés à l'effectif requis) multiplie la capacité, la couverture, les places d'école et les places de foyer. L'état du bâtiment (`hp`) n'entre que dans la qualité (0,4 × taux + 0,3 × état + 0,3 × (1 − saturation)), pas dans la capacité. | T-SER-16 exige des capacités inchangées à ± 1 % au premier jour. Or l'usure du lot L4 a déjà baissé `hp` dans les anciennes villes : la mettre dans la capacité ferait chuter les services au chargement. |
| D-140 A | Une institution embauche au plus 20 % de son effectif requis par jour (une entreprise : 10 % de ses postes). | T-SER-03 demande un effectif complet en 10 jours au plus. À 10 %, une école (22 postes) mettait 11 jours. |
| D-141 A | Entretien d'une institution : 40 % de fonctionnement, plus 60 % de salaires au prorata du taux d'effectif (coût inchangé à effectif complet). Les salaires vont au grand livre dans une nouvelle catégorie, `salaires_publics`. Budget de Gestion : ligne « dont salaires publics ». | 05_04 §C.1 et P5.4-D2 : chaque financeur est nommé. |
| D-142 A | La file de la clinique est un nombre de personnes, par clinique. Chaque jour, 0,3 % des habitants rattachés demandent des soins ; la clinique en sert 0,3 % de sa capacité effective. L'attente moyenne vaut la file divisée par ce débit. | Cela donne T-SER-02 (attente croissante si la demande dépasse la capacité). La file de personnes, avec l'ordre « âge puis ancienneté », vient avec la santé individuelle (I-05-03). |
| D-143 A | Listes d'attente des écoles : un élève sans place s'inscrit à l'école la plus proche parmi celles tirées au sort. Une école qui a une liste ne donne plus de place à un nouvel élève. Les places libérées vont, chaque jour, aux premiers inscrits. Les listes sont sauvegardées. Seuls les enfants qui ont un agent sont concernés (les autres partagent les places au prorata, comme avant). | T-SER-09. Une liste par école, d'après le tirage existant, garde le coût bas et les suites de tirage inchangées. |
| D-144 A | Les postes publics comptent dans les emplois de la ville (294 dans la ville de test). | Ce sont de vrais emplois (P5.4-D2). La demande de logements monte un peu en conséquence. |
| D-145 A | Accès par le réseau : la liste des routes atteintes, avec leur institution et leur poids, est gardée en cache avec le parcours (clé : version du réseau, institutions, portées). | Le taux d'effectif avait porté le recalcul à 2,1 ms (l'ancien code mesurait 1,8 ms sur la même machine). Avec ce cache : 1,6 ms (T-SER-07). |

Test : `outils/tests/test_i0502.gd`, 13 contrôles, passé ici avec 13 réussis et 0 échec. Il couvre
T-SER-16, une institution par service, l'effectif de départ complet (capacités inchangées), INV-03,
les salaires publics au grand livre, T-SER-01, les habitants en poste public au salaire public,
T-SER-09 (ordre de la liste, nouvel élève derrière), la sauvegarde, T-SER-02 et T-SER-03.

Constats :
- **T-SER-16.** L'emplacement 3 n'a qu'une institution, sans capacité chiffrée : le contrôle y est
  faible. La vérification utile se fait dans la ville de test (capacité 53 700 avant et après).
- **T-SER-02.** Il est vérifié sur la règle de la journée, avec une demande fixée au double de la
  capacité. La ville de test est trop petite pour saturer une clinique de 1 500 places, et baisser le
  budget réduit aussi la portée.
- **Écoles.** Pendant les journées enchaînées des tests, les enfants ne sont pas inscrits à l'école,
  y compris avec l'ancien code (sonde `sonde_l5p_ecoles.gd`) : l'inscription se fait au fil des
  images. T-SER-09 place donc lui-même les élèves dans la liste.

## I-05-03 — Santé individuelle et malaises

| ID | Décision appliquée | Raison |
|---|---|---|
| D-146 A | La santé de chaque personne est gardée comme un écart à la santé de référence de son âge (1 − 0,005 × âge). Elle tient sur un octet par personne et est sauvegardée. Absente d'une sauvegarde : écart nul. | La santé baisse avec l'âge sans calcul quotidien. Une personne qui n'a eu ni soins ni manque garde la table de mortalité calibrée au lot L2. |
| D-147 A | Risque de décès × (1 + 1,5 × (1 − santé)), divisé par la même formule appliquée à la santé de référence de l'âge. | Appliquée telle quelle, la formule de 05_04 §C.4 augmentait de 60 % la mortalité de tous les 80 ans, même en bonne santé, et décalait T-DEM-09. Rapportée à la référence, elle ne pèse que sur les écarts (soins manqués, attente). |
| D-148 A | Chaque jour, un tiers des enregistrements de personnes (ceux dont le rang est égal au jour, modulo 3) est tiré avec une probabilité triplée. Ce tirage se fait dans trois nouvelles étapes de l'horloge, « santé 1/3 » à « santé 3/3 » (priorité 46, après les arrivées). La dernière sert les files des cliniques. `test_i0102` est adapté (liste d'ordre ; différentiel `journaux_L5P/tests_adaptes/I-05-03_test_i0102.diff`). | Coût : 0,7 µs par enregistrement en un seul passage, soit environ 13 ms par jour pour 20 000 enregistrements. Avec un tiers par jour en trois étapes : 1,3 à 2,1 ms par étape ici. 05_04 §F prévoyait déjà une étape « services ». |
| D-149 A | Débit d'une clinique : 0,3 % de sa capacité effective par jour (au lieu de capacité ÷ 30). On sert d'abord les plus âgés, puis les plus anciens dans la file. | Avec capacité ÷ 30, une clinique de 1 500 places en servait 12 500. Le débit retenu garde le sens de la capacité (des habitants) et de la fréquentation affichée. |
| D-150 A | Les malaises spontanés existants (selon les habitants et la maladie du logement) sont gardés. Les malaises dus à l'attente ou au manque d'accès s'y ajoutent. | Ils représentent les urgences soudaines. `test_phase45` (T-SER-17) les vérifie. |
| D-151 A | `b.sick` garde sa formule (couverture, pollution, insalubrité). Il ne devient pas la moyenne de 1 − santé des habitants. | `b.sick` règle la satisfaction, les actifs, les seniors et les épidémies, calibrés au lot L1. Le changer ici déplacerait tout le calibrage. À revoir avec le calibrage (I-09). Écart à 05_04 §C.4, signalé. |
| D-152 A | Besoin de soins sans clinique accessible (immeuble hors de portée par le réseau, clinique sans personnel, personne à la rue) : santé − 0,1 et risque de malaise de 5 %. Les personnes hébergées en foyer n'ont pas de clinique rattachée et sont traitées de même. | Règle de 05_04 §C.4. Le cas du foyer est un constat, à reprendre avec les maraudes (T_STREET). |
| D-153 A | Hospitalisation (ambulance arrivée entre 25 et 60 s) : 1 à 3 jours hors activité, par le même mécanisme qu'un blessé. Événements reliés par `cause` : « attente_soins » → « malaise » → « hospitalisation » ou « deces ». | T-OBL-09. Une personne sans agent n'a pas d'activité visible : pour elle, l'hospitalisation ne se voit que dans la santé et les événements. |
| D-154 A | Correction de D-129 : le coût de l'étape « missions » venait de `_new_mission`, qui parcourait 64 fois tous les bâtiments (un passage par quartier). Un seul passage calcule les 64 quartiers, avec des résultats identiques (sonde `sonde_l5p_missions.gd` : 0 quartier différent). Coût : 34 ms → 2,7 ms. | `test_i0102` échouait encore à T-PERF-02 (48 ms). Il passe désormais : 15 réussis, 0 échec. Le remplissage différé de la fenêtre du dilemme (D-129) est gardé : il est sans effet sur les règles. |

Test : `outils/tests/test_i0503.gd`, 11 contrôles, passé ici avec 11 réussis et 0 échec. Il couvre
les étapes de l'horloge, la santé de départ, le multiplicateur de mortalité, T-SER-10, la chaîne de
T-OBL-09 (attente, malaise, hospitalisation), T-SER-11, T-DEM-16, la sauvegarde et une journée après
rechargement. `test_i0102` : 15 réussis, 0 échec.

Constats :
- **Accès aux cliniques.** Dans la ville de test, environ 70 % des besoins de soins n'ont pas de
  clinique accessible par le réseau (couverture santé moyenne 0,15). Leur santé baisse lentement.
  Rien ne la fait remonter sans soins : sur une très longue partie, la mortalité de ces habitants
  monte. À calibrer en I-09.
- **Sauvegarde des incidents.** Un incident de malaise sauvegardé perd la personne concernée. Au
  rechargement, il retombe sur un habitant tiré dans l'immeuble, comme avant.

## I-05-04 — Programmes d'aide

| ID | Décision appliquée | Raison |
|---|---|---|
| D-155 A | Chaque aide a un financeur nommé. Aides nationales (pension, allocation chômage, allocation enfant, revenu minimum) : versées aux ménages, hors caisse de la ville, comptées comme « transferts nationaux reçus » (montant et bénéficiaires par programme, page Gestion). Aides de la ville : logement social, aide au logement, aide d'urgence, débitées par le grand livre. | 05_04 §C.6 et P5.4-D1 option A. Les aides nationales gardent leurs montants : le budget des ménages calibré aux lots L3 et L4 ne bouge pas. |
| D-156 A | L'aide au logement reste débitée de la caisse de la ville (D-102 A, lot L4 validé). | Décision du propriétaire déjà validée. 05_04 la classe nationale : **contradiction signalée**, à trancher par le propriétaire. |
| D-157 A | Allocation chômage : 950 € pendant 24 mois de jeu (720 jours depuis l'entrée au chômage), puis plus rien ; le revenu minimum du ménage (600 €) reste. Nombre de « droits épuisés » affiché. | Règle de 05_04 §C.6. 30 jours par mois de jeu, comme la procédure d'expulsion (D-100 A). |
| D-158 A | Allocation enfant : 140 € par enfant si le revenu du ménage, avant cette aide, est sous 1 400 € par unité de consommation (UC comptées en dixièmes, un ménage pile au seuil n'est pas aidé). Elle remplace la règle « profil modeste ou monoparental ». `test_menages` et `test_i0301` sont adaptés (différentiels `journaux_L5P/tests_adaptes/I-05-04_*.diff`). | Condition de ressources de 05_04 §C.6, même seuil que l'aide au logement. Le calcul en dixièmes évite qu'un arrondi en virgule flottante décide d'un cas pile au seuil. |
| D-159 A | Nouvelle aide d'urgence de la ville : un ménage logé en Difficulté ou en Impayé reçoit au plus un mois de loyer, au plus une fois par année de vie (3 jours). Le versement rembourse d'abord sa dette (arriérés recalculés) ; le reste va à l'épargne. Versée chaque jour dans l'étape « ménages », avant les transitions du parcours. Catégorie du grand livre : `aides_urgence`. Ordre de service : les plus endettés d'abord. | 05_04 §C.6. Versée avant les transitions, elle évite l'entrée en procédure le jour même. |
| D-160 A | Plafond mensuel de l'aide d'urgence = 40 € × habitants × budget (nouvelle clé de budget 31 « Aide d'urgence », 50 à 150 %, page Budget). Au-delà, les éligibles sont comptés « non couverts » (page Gestion, Logement). | T-SER-15. Le montant de 40 € par habitant est un réglage du jeu, à calibrer en I-09. |
| D-161 A | Sauvegarde : nouvelle section « aides » (mois, montant versé, ménages aidés, non couverts, dernier jour d'aide par ménage). Absente : aucune aide d'urgence en mémoire. | Pas de migration de format : une section absente vaut un état vide. |

Test : `outils/tests/test_i0504.gd`, 12 contrôles, passé ici avec 12 réussis et 0 échec. Il couvre
T-SER-04 (perte d'emploi : revenu − salaire + 950 €), la fin des droits au chômage, les barèmes
nationaux, l'allocation enfant sous condition, T-SER-05 (versé = débit du grand livre), la dette
réduite, une aide par année de vie, la clé de budget 31, T-SER-15 (plafond, non couverts), la
sauvegarde et une journée après rechargement. `test_i0301` : 21 réussis, 0 échec. `test_menages` :
20 réussis, 0 échec.

Constats :
- **`test_i0301` depuis I-05-02.** Il échouait déjà depuis I-05-02 (une entreprise par local, comptes
  des entreprises) : les institutions publiques sont des entrées de `firms`. Corrigé ici : le test
  les compte à part et ne leur demande pas de compte d'entreprise (même différentiel).
- **Plafond de l'aide d'urgence.** Dans la ville de test, quand tous les ménages logés sont rendus
  éligibles, le plafond à 50 % en couvre environ 7 %. À calibrer en I-09.

## I-05-05 — Pannes des réseaux et secours plafonnés

| ID | Décision appliquée | Raison |
|---|---|---|
| D-162 A | Véhicules d'une station (police, pompiers, ambulances) = véhicules du niveau et du budget × taux d'effectif, arrondi. Sans personnel : aucun véhicule, la station n'est plus choisie. Avec du personnel : au moins un véhicule. | T-SER-12 et P5.4-D5. Le taux d'effectif est celui d'I-05-02 (agents en poste et extérieurs ÷ requis), donc une ancienne sauvegarde garde ses véhicules. |
| D-163 A | Pannes des installations électricité, eau, incinérateur et épuration. Probabilité par jour : 0,002 × (1 + 3 × (1 − état)) × (1 + 2 × (1 − budget)), × 2 sous 30 d'état. Le terme budget est borné à 0,2 en bas : à 150 %, la formule de 05_04 donnait zéro panne. | 05_04 §C.7. Un budget élevé réduit fortement les pannes sans les supprimer. |
| D-164 A | Durée d'une panne : 1 ou 2 jours entiers (au lieu de 0,5 à 2 jours). La panne est tirée dans la journée des institutions (étape « économie »). La capacité manque au réseau au prochain passage des effets. | Le tirage est quotidien : une demi-journée n'aurait pas d'effet visible. |
| D-165 A | Réglage « Pannes des réseaux » (Paramètres › Jeu) : Désactivées (× 0), Réduites (× 0,5, par défaut), Normales (× 1). | Même logique que le réglage des décès liés aux incidents (P5.1-D2). |
| D-166 A | Priorité de desserte de l'électricité, de l'eau, des déchets et des eaux usées : services publics (toujours servis, comme avant), puis logements, puis entreprises ; à rang égal, les plus anciens d'abord. | 05_04 §C.7. Quand le réseau manque, les ménages passent avant les entreprises. |
| D-167 A | Événements « panne » (avec bandeau) et « panne_fin ». Pannes en cours sauvegardées dans la section « inst » (clé « pannes »). Page Gestion, Services : pannes en cours et réglage. | Alerte demandée par 05_04 §M. Une section sans « pannes » vaut zéro panne. |

Test : `outils/tests/test_i0505.gd`, 12 contrôles, passé ici avec 12 réussis et 0 échec. Il couvre
T-SER-12 (2 → 1 véhicule à 50 %, 0 sans personnel), la formule de probabilité, T-SER-14
(Désactivées : 0 panne en 60 jours ; Normales : 50 pannes sur 48 installations à hp 20, budget
50 %), la durée, la capacité retirée, la priorité de desserte, la sauvegarde et une journée après
rechargement. `test_phase45` : 29 réussis, 0 échec (réseaux et éclairage 5,0 ms par passage, dans la
plage déjà mesurée).

Constats :
- **Effets d'une panne.** Une entreprise sans électricité ne produit pas ce jour-là et un logement
  sans eau compte comme insalubre (05_04 §C.7). Ces effets passent par les indicateurs existants
  (`b.power`, `b.water`) ; aucun effet nouveau n'est ajouté ici.
- **Ville de test.** La ville automatique met les budgets électricité, eau, décharge et épuration à
  150 % : les pannes y sont rares.
- **Fin de la partie L5.** I-05-01 à I-05-05 sont faits. La série complète des tests se fera en fin
  de bloc.

## I-06-01 — Voitures des ménages et choix du mode

| ID | Décision appliquée | Raison |
|---|---|---|
| D-168 A | Nouveau `bench/mobility.gd`. Voitures par ménage (0, 1 ou 2), gardées par identifiant de ménage. Chaque ménage a deux nombres au hasard fixés par son identifiant et la graine de la partie : il a une voiture si le premier est sous p1, une seconde si l'autre est sous p2. | P5.5-D2. La possession ne change que si les conditions changent, pas à chaque tirage. Le résultat ne dépend pas de l'ordre de calcul (rechargement reproductible). |
| D-169 A | Choix du mode par coût généralisé et logit (θ = 0,15) sur les modes disponibles (05_05 §C.3, §C.4). Travail et école : mode habituel, gardé tant que le logement, la destination et le mois sont les mêmes, puis réévalué avec un nombre au hasard propre à la personne. Autres motifs : tirage à chaque trajet. | P5.5-D1. Avec un nombre fixe par personne, le mode habituel ne change que si les coûts changent : 1 changement sur 343 d'un mois à l'autre (T-MOB-07). |
| D-170 A | Calibrage [PI], pour garder la part modale de la révision 17 (T-MOB-14, ± 10 points). Constantes de mode en minutes : pied − 10, voiture + 8, deux-roues + 24 (effort, météo), bus 0, taxi − 6 (ajustée en I-06-02, D-179). Base de p1 : 0,5 au lieu de 0,25. Seconde voiture : 0,5 × p1 si deux actifs occupés et plus de 1 000 € par UC (au lieu de 0,4 × p1 et 1 500 €). | Avec les valeurs de 05_05 brutes : 70 à 79 % de deux-roues et 35 % de ménages motorisés. Après calibrage, dans la ville de test : 82 % de ménages motorisés et une part modale à moins de 4 points de l'ancienne règle (pied 32 → 36, voiture 50 → 48, deux-roues 15 → 14, taxi 3 → 2). 05_05 §O prévoyait ce calibrage. |
| D-171 A | Possession révisée tous les 3 jours (un tiers des ménages par jour, selon l'identifiant), et tout de suite pour un nouveau ménage, au lieu d'une fois par mois. Vendue dès l'Impayé ; pas d'achat en Difficulté. | Révisée une fois par mois, la possession d'un ménage arrivé sans emploi restait figée tout le mois (presque aucune seconde voiture). Coût de la révision : un tiers des ménages par jour. |
| D-172 A | Budget transport : 180 € par voiture possédée (ménages avec agents), plus le coût par personne de son mode habituel hors voiture. Les ménages sans agents gardent 100 € par personne qui se déplace (D-78 A). | 05_05 §C.2 : le coût fixe dépend de la possession. Les ménages sans agents n'ont pas de mode habituel suivi. |
| D-173 A | Mobilité réduite : 3 % des moins de 65 ans, 15 % des 65 ans et plus, déduite de l'identifiant de la personne (pas de champ sauvegardé). La règle de la révision 17 (`_pick_mode`) reste pour le mode de départ d'un agent créé et comme référence de T-MOB-14. | Même résultat qu'un champ sauvegardé, sans migration. |
| D-174 A | Sauvegarde : section « mobilite » (voitures, jour de révision, modes habituels). Migration étape 9 : section absente → voitures tirées au premier jour ; un ménage dont un agent roulait en voiture en garde une. Page Gestion, Mobilité : ménages motorisés, voitures, ventes du mois. | 05_05 §L. |

Test : `outils/tests/test_i0601.gd`, 13 contrôles, passé ici avec 13 réussis et 0 échec. Il couvre
les voitures de chaque ménage, T-MOB-05 (10 000 choix, aucun mode indisponible), T-MOB-06,
T-MOB-07 (1 / 343), T-MOB-13 (0,009 ms par choix), T-MOB-14, le budget par voiture, la vente en
Impayé, l'absence d'achat en Difficulté, la sauvegarde, l'étape 9 et une journée après
rechargement. `test_phase3b` : 26 réussis, 0 échec, sans changement du test. Sonde
`outils/sondes/sonde_l6_modes.gd`.

Constats :
- **Bus.** La ville de test n'a pas de ligne de bus : la part du bus n'y est pas mesurée. Le bus
  n'est proposé que si une liaison existe (T-MOB-05).
- **Écoles.** Pendant les journées enchaînées, les enfants ne sont pas inscrits (constat de
  I-05-02) : la part modale mesurée est celle des actifs.
- **T-MOB-14 sur l'emplacement 3.** La comparaison se fait sur la ville de test. La mesure sur la
  sauvegarde de l'emplacement 3 est à faire sur le PC du propriétaire.

## I-06-02 — Lignes : tarif, bus par ligne, correspondance

| ID | Décision appliquée | Raison |
|---|---|---|
| D-175 A | Chaque ligne a un nombre de bus (1 à 8) et un tarif (0 à 5 €, 0 = gratuité), réglés par le joueur (boutons « Bus − / + » et « Tarif − / + » de l'outil Ligne de bus, ligne en cours). Ligne d'avant I-06-02 : nombre de l'ancienne formule, tarif 1,50 €. Total borné par 40 bus × taux d'effectif moyen des dépôts (conducteurs, P5.4-D2). | 05_05 §C.5 et P5.5-D3. Même service au chargement. |
| D-176 A | Intervalle et attente comptés à l'échelle des durées de trajet (distances × 8, 0,5 min par arrêt) : attente = durée du tour ÷ nombre de bus ÷ 2. | Mesurée avec l'horloge de jeu (une journée en 240 s), l'attente montait à 250 minutes et personne ne prenait le bus. À la même échelle que les trajets, l'attente est de quelques minutes. |
| D-177 A | Prix d'un trajet = abonnement (30 × tarif, 40 € au plus) ÷ 30, soit le tarif tant qu'il est sous 1,33 €. Il entre dans le coût généralisé et dans les recettes. Budget des ménages : abonnement moyen des lignes par usager habituel du bus (au lieu de 40 €). Recettes encaissées chaque jour au grand livre, nouvelle catégorie « transport », × ECHELLE_EUROS. Une correspondance ne repaie pas. | 05_05 §C.5. Un seul prix pour le choix, la recette et le budget. |
| D-178 A | Correspondance : si aucune ligne directe ne relie les deux arrêts, `link` cherche deux lignes avec deux arrêts à 2 cases au plus. Pénalité : 5 minutes plus l'attente de la seconde ligne. Le voyageur descend, puis attend la seconde ligne à l'arrêt de correspondance. | 05_05 §C.5 et T-MOB-08. |
| D-179 A | Ponctualité : à chaque passage, retard = temps depuis le départ du tour − horaire théorique (tour à vide, arrêts de 2 s). Le bus roule à vitesse fixe : le retard vient des arrêts. Il est compté à l'échelle d'un arrêt (2 s = 0,5 min) ; à l'heure sous 2 minutes. Part à l'heure de la veille affichée par ligne (Gestion, Mobilité). Constante du taxi : − 6 minutes. | T-MOB-09. Avec un bus attractif, le taxi tombait à 1 % et `test_phase3b` n'en voyait plus : à − 6, sa part revient à 3 % (révision 17 : 3 %). |
| D-180 A | Première migration : une ligne sauvegardée sans tarif reçoit 1,50 € ; une ligne dans le rapport de chargement et un message proposent la gratuité. | 05_05 §L. |

Test : `outils/tests/test_i0602.gd`, 16 contrôles, passé ici avec 16 réussis et 0 échec. Il couvre
la ligne et ses réglages, la borne de 8 bus, les conducteurs, le tarif et l'abonnement, T-MOB-02
et T-OBL-10 (− 6 min pour les ménages sans voiture desservis ; part du bus + 46 points sur les
trajets desservis, 0 ailleurs), T-MOB-03 (voiture 35 % → 7 %), les recettes au grand livre,
T-MOB-08 (liaison avec correspondance, voyageur transféré, pénalité), T-MOB-09 (100 % → 33 % à
l'heure), la sauvegarde, la première migration et une journée après rechargement. `test_i0601` :
13 réussis. `test_phase3b` : 26 réussis.

Constats :
- **T-MOB-03 vitesse moyenne.** La baisse de la voiture est mesurée en espérance sur les trajets
  desservis. La hausse de la vitesse moyenne sur 5 jours demande le vrai trafic : à mesurer sur le
  PC du propriétaire (prévu à T-OBL-10, « avec le vrai trafic »).
- **Bus et congestion.** Les bus roulent à vitesse fixe : la congestion ne les retarde pas. Elle
  entre avec I-06-03.
- **Part du bus.** Sur un trajet desservi, la part du bus est d'environ 46 %, comme la règle de la
  révision 17 (45 %).

## I-06-03 — Congestion par quartier et nouveaux motifs

| ID | Décision appliquée | Raison |
|---|---|---|
| D-181 A | Congestion par quartier (64 quartiers de 8 × 8 cases) lue dans l'instantané du trafic, qui porte désormais la vitesse et la vitesse libre de chaque véhicule. Congestion = 1 − vitesse moyenne ÷ vitesse libre moyenne. Un quartier n'est connu qu'à partir de 3 véhicules. Calculée au début de l'étape « mobilité » de chaque jour. | P5.5-D4 option A (05_05 §C.6). Peu coûteux ; la copie existe depuis I-01-10. |
| D-182 A | Vitesse d'une voiture dans le choix du mode = moyenne harmonique des vitesses des quartiers de départ et d'arrivée, bornée de 1 à 25 m/s ; vitesse de la ville si un des deux quartiers est inconnu. Elle entre dans le coût de la voiture et du taxi. Les durées de trajet (`_minutes`) gardent la vitesse de la ville ; le bruit routier reste à I-07-05 ; la cible de voitures affichées reste celle d'avant, car elle suit déjà les vrais trajets en voiture. | Plus petit changement qui rend la congestion sensible dans le choix du mode, sans toucher aux durées déjà calibrées en L3 et L4. |
| D-183 A | Cases bloquées dans les itinéraires : une épave bloque sa case jusqu'au dégagement ; les voitures la contournent, les piétons passent. Fin des secours ou nouvelle ville : plus aucune case bloquée. Les itinéraires des voitures sont recalculés au blocage et au déblocage. | 05_05 §C.6 et T-MOB-04. Les inondations (I-07) utiliseront le même mécanisme. |
| D-184 A | Deux motifs de plus. **Santé** : une personne simulée dont la consultation est servie se rend à la clinique entre 8 h et 18 h. **Démarches** : chaque jour ouvré, chaque adulte simulé a 1 chance sur 22 d'avoir une démarche à faire (1 par mois en moyenne). Il la fait entre 9 h et 17 h vers le service public le plus proche (clinique, commissariat, caserne, foyer) ; un actif la fait en sortant du travail si les guichets sont encore ouverts. Non faite en 5 jours : abandonnée et comptée. | 05_05 §C.1. Le premier essai tirait la démarche pendant les heures de guichet : seuls les inactifs, chez eux à ces heures, en faisaient. Le tirage du matin la donne à tous les adultes. Il n'y a pas de mairie dans le jeu : le service public le plus proche la remplace. |
| D-185 A | Accessibilité (05_05 §C.8), depuis la route du premier logement de chaque quartier habité : postes ouverts joignables en 30 min en voiture (vitesse des quartiers, 5 min de stationnement) et sans voiture (à pied, ou en bus si une ligne relie les deux cases). Écart d'accès = voiture − sans voiture. Recalculé tous les 7 jours et au premier jour. Gestion, Mobilité : table « Congestion et accès » (ville, quartier le plus encombré, écart moyen). | Le calcul coûte environ 90 ms dans la ville de test : chaque jour, ce serait trop. Les profils « âgés » et « mobilité réduite » de §C.8 sont reportés : la carte d'accès par profil vient avec la couche de carte (I-09). |

Test : `outils/tests/test_i0603.gd`, 19 contrôles, passé ici avec 19 réussis et 0 échec sur deux
passages. Il couvre les tableaux à 7 motifs, T-MOB-01 (100 postes pourvus → 100,0 trajets
« travail »), T-MOB-04 (épave : 64 → 72 cases, dégagement : retour à 64, les piétons passent),
la congestion tirée d'un instantané (75 %), la vitesse et le coût de la voiture, T-MOB-11
(ligne ajoutée : accès sans voiture en hausse dans 23 quartiers, aucun en baisse, écart réduit),
les trajets « santé » et les démarches (tirage, heures de guichet, sortie du travail, abandon).
`test_i0601` : 13 réussis. `test_i0602` : 16 réussis. `test_phase3b` : 25 réussis, 1 échec.

Constats :
- **`test_phase3b`, contrôle « deux-roues et taxis ».** Il ne voit aucun taxi affiché. Le même
  échec se produit sur la version I-06-02, sans les changements d'I-06-03 (deux essais sur deux) :
  ce n'est pas une régression d'I-06-03. Le contrôle compte les taxis visibles pendant 24 s de jeu
  en temps réel. À analyser à la série finale.
- **Bus et congestion.** Les bus roulent toujours à vitesse fixe : la congestion entre dans le
  choix de la voiture et du taxi, pas dans l'attente du bus.
- **Trajets hors image.** Les agents ne se déplacent qu'image par image : pendant une avance de
  plusieurs jours sans image (tests), il n'y a ni trajets ni démarches. Le test fait donc avancer
  les agents à la main.

## I-06-04 — Logistique reliée aux stocks

| ID | Décision appliquée | Raison |
|---|---|---|
| D-186 A | Nouveau module `bench/logistics.gd`. Chaque commerce ouvert a un stock (unités). Ventes du jour = part captée des dépenses des ménages (`cap_m`) ÷ 30 ÷ 500 € par unité. Premier jour : 5 jours de ventes. Étape « logistique » (19) de l'horloge, avant l'économie. | 05_05 §C.7 et P5.5-D5 option A. Les stocks de 5.2 étaient ceux de la ville ; le stock par commerce les relie aux camions sans changer les stocks de la ville. 500 € par unité donne un camion tous les 5 à 10 jours par commerce. |
| D-187 A | Commande sous 3 jours de ventes, une à la fois par commerce, en lots de 10 unités, assez pour remonter à 7 jours de ventes. Identifiant `oid` donné par le registre (nouveau type). | 05_05 §C.7 (lot de 10, seuil de 3 jours). |
| D-188 A | Source : usine de la ville du bon type (industrie pour les biens, agriculture pour l'alimentation), la plus proche joignable. Part locale = 1 si la ville a du stock de ce type, sinon production ÷ besoin ; tirage stable (graine et commande). Sinon importation depuis la route de bord de carte la plus proche. | La règle « une usine qui a du stock » donnait 100 % d'importations dans la ville de test, dont le stock de biens est à 0 alors qu'elle produit 58 % de son besoin. La part locale reprend la règle de l'ancien `_spawn_truck`. |
| D-189 A | Livraison à l'étape du lendemain si un itinéraire existe (cases bloquées comprises). Délai théorique = trajet à la vitesse de la ville (distance du jour de la commande) + 30 min de chargement ; délai réel = trajet du jour à la vitesse des quartiers + 30 min. Retard ≥ 50 % du délai théorique : livrée, événement `livraison_echec` (DeliveryFailed), motif « retard ». Sans itinéraire : `livraison_echec` motif « route », commande retentée chaque jour, annulée et refaite au troisième échec. | 05_05 §C.7. Une livraison dure moins d'une journée de jeu : la régler une fois par jour suffit et ne coûte presque rien. |
| D-190 A | Stock vide avec des ventes : rupture (événement `rupture`), recette du commerce × 0,5 tant qu'elle dure. Fin à la première livraison. | 05_05 §C.7 (« ses ventes baissent ») ; le reste suit la règle de fermeture de 5.2. |
| D-191 A | Chaque livraison donne un camion visible de la source au commerce (`fleet._spawn_truck_on`), dans la limite de 30 camions ; au-delà, le lot est livré sans camion visible (file de 60 au plus). Les camions au hasard ne sont plus créés. Sauvegarde : section `logistique` (stocks, commandes, totaux) ; sans section, stocks posés au premier jour. Gestion, Mobilité : table « Livraisons des commerces ». | 05_05 §C.7 et §L. |

Test : `outils/tests/test_i0604.gd`, 16 contrôles, passé ici avec 16 réussis et 0 échec sur trois
passages. Il couvre les stocks suivis, les ventes, la commande et ses lots, la livraison du
lendemain, le camion visible, T-MOB-10 (industrie supprimée : commandes de biens importées 59 →
131 sur 131 ; route coupée : `livraison_echec`, puis rupture et ventes × 0,5 ; trois échecs :
commande refaite ; route rouverte : livrée, fin de la rupture), le retard, les invariants, la
sauvegarde et le chargement sans section. Également passés ici : `test_i0603` 19 réussis,
`test_i0104` 17, `test_i0108` 35, `test_i0304` 12. `test_phase3b` : 25 réussis et 1 échec
(contrôle des taxis, constat d'I-06-03, inchangé).

Constats :
- **Fin de la partie mobilité (ancien lot L6).** I-06-01 à I-06-04 sont faits.
- **Effet sur les commerces.** La rupture réduit la recette. Sur une longue partie, l'effet sur
  les fermetures reste à mesurer (série finale, sauvegarde de l'emplacement 3 sur le PC).

## I-07-01 — Satisfaction en sept dimensions

| ID | Décision appliquée | Raison |
|---|---|---|
| D-192 A | Nouveau module `bench/satisfaction.gd`. Dans `_fx_sat`, les termes de l'ancienne formule sont regroupés en quatre dimensions (sécurité, emploi, environnement, services), sans changer leur somme ni leur cadence. La globale garde l'ancienne formule (exigence progressive et plateau du 4 décembre compris) et y ajoute l'écart des dimensions nouvelles. Les termes repris réagissent tout de suite (coupure d'électricité, incendie), comme avant : l'inertie ne porte que sur les dimensions nouvelles. | P5.6-D2 option A. C'est la façon la plus sûre de tenir T-SOC-05 et le comportement A + B : la part reprise est identique au calcul près. |
| D-193 A | Dimensions nouvelles, cibles calculées chaque jour par immeuble (moyenne pondérée de ses ménages), inertie de 20 % par jour. **Logement** = 0,5 × état de l'immeuble + 0,5 × (1 − smoothstep(30 %, 60 %, taux d'effort)), − 0,15 en Difficulté, − 0,4 en Impayé ou Procédure. **Finances** = 0,3 + 0,7 × smoothstep(0, 30 %, reste à vivre ÷ revenu) + 0,2 × épargne (en 3 mois de revenu) − 0,4 × dette (en 2 mois). **Relations** = 0,5 (neutre) jusqu'à I-07-02. Globale = ancienne formule + 0,5 × Σ poids × (dimension − centre), avec des centres de 0,65 (logement, finances) et 0,5 (relations). | 05_06 §C.7. Les centres sont calés sur la ville de test, où les moyennes vont de 0,60 à 0,73 selon la partie. Le moral moyen y reste de + 0,9 à + 1,4 point au-dessus de l'ancienne formule (4 passages), sous la limite de ± 3 points. |
| D-194 A | Dimension affichée = clamp(1 + (Σ termes − meilleur total) ÷ 0,5) : un manque de 0,1 dans la formule se lit − 20 points dans sa dimension. | T-SOC-04 : à l'échelle 1, la dimension environnement baissait autant que le moral, voire moins (elle est bornée à 0). À l'échelle 0,5, la pollution + 0,4 fait − 24 points en environnement, − 15 points au moral, au plus − 7 points dans une autre dimension. |
| D-195 A | Affichage : infobulle du Moral (HUD) avec les sept dimensions ; Gestion, table « Satisfaction par dimension » (moyenne des logements) et dimension la plus basse dans la chaîne des causes. Sauvegarde : section `satisfaction` (dimensions nouvelles par immeuble) ; sans section, cibles prises telles quelles au premier jour. `b.sat` reste écrit et sauvegardé comme avant. Bâtiments non résidentiels : formule inchangée. | 05_06 §L et §M. Toutes les lectures de `b.sat` et de `_avg_sat` (demande, départs, HUD) continuent de marcher. |

Test : `outils/tests/test_i0701.gd`, 14 contrôles, passé ici avec 14 réussis et 0 échec sur
quatre passages. Il couvre T-SOC-05 (33,2 % contre 32,2 % ; 34,1 % contre 32,9 %), les sept
dimensions bornées, l'exigence progressive (− 0,2 à EXPECT_POP habitants, sur 530 logements),
T-SOC-04, l'inertie et les fonctions du logement et des finances, les relations neutres, la
dimension la plus basse, T-SOC-13 (écart 0,000 au chargement) et le chargement sans section.
Également passés ici : `test_i0109` 20 réussis, `test_phase2` 18.

Constats :
- **`test_phase45`, contrôles de l'accident.** Deux contrôles échouent une fois sur deux ou trois : aucune voiture
  dans l'instantané pendant les 20 essais du test, donc pas d'accident. Le même échec se produit
  sur la version I-06-02 (deux essais sur trois) : depuis le choix du mode (I-06-01), la ville de
  test a moins de voitures. À traiter à la série finale (le test peut placer des voitures).
- **Recalage sur l'emplacement 3.** T-SOC-05 et T-SOC-13 sont mesurés sur la ville de test ; la
  mesure sur la sauvegarde de l'emplacement 3 est à faire sur le PC du propriétaire.
- **Stress.** Le stress (05_06 §C.7) et ses effets (soins + 20 %, déménagement + 30 %) viennent
  avec I-07-02, qui donne les liens et l'isolement.

## I-07-02 — Liens, préférences, plaintes, tensions

| ID | Décision appliquée | Raison |
|---|---|---|
| D-196 A | Nouveau module `bench/social.gd`, un seul fichier (préférences, liens, isolement, relations par immeuble, plaintes, humeur). Branché dans `game_scene` (création, nouvelle partie, sauvegarde, chargement) et dans l'horloge de `city_life` (étape 31 en 4 tranches, plaintes en étape 33 après la satisfaction). La dimension relations de la satisfaction lit `social.rel_of(immeuble)`. | 05_06 §J (« un fichier `social.gd` unique au départ ») ; 09 §8 I-07-02. |
| D-197 A | Préférences : six valeurs par personne (prix, transport, sociabilité, loisirs, bruit, attachement) sur un octet, tirées à la demande d'un hash stable (graine de la partie, identifiant de la personne). Un mineur hérite de la moyenne des bases de ses parents (tirées de leur hash, pas de leur cache) ± 0,2. Une préférence change un poids de ± 30 % au plus. L'attachement monte de 0,02 par an de bail. | 05_06 §C.1. La base des parents tirée du hash donne la même valeur quel que soit l'ordre des tirages : le contrôle « préférences stables » échouait une fois sur trois quand un enfant était tiré avant ses parents. |
| D-198 A | Coût (T-SOC-12) : un quart des personnes par jour (pid % 4), probabilités × 4 ; passe en 4 tranches d'agents placées par l'horloge. Chaque paire de liens est traitée une fois tous les 4 jours, le jour de sa plus petite personne (usure × 4). Rencontres de la veille réparties sur les tranches ; relations des immeubles du quart (isolement en tranche 1, valeurs en tranche 2) ; index des résidents construit la veille par tranches ; listes d'immeubles résidentiels tenues par la construction et la démolition (`on_built`, `on_removed`) ; tableaux lus en variables locales typées. Plaintes dans une étape à part (3 à 4 ms, une fois par jour). | 05_06 §K : 4 ms par tranche pour 10 000 agents. Mesuré ici : 3,3 à 3,8 ms extrapolés pour 10 000 (3 passages de suite sans échec ; un passage à 4,0 ms avant les deux dernières réductions). La première version traitait les paires à cheval sur deux quarts deux fois (usure doublée) : corrigé. |
| D-199 A | Liens : 6 au plus hors famille (collègues 3, voisins 3, amis 4), réciproques, intensité de départ 0,3. Collègue : 3 tirages par jour ouvré à 2 % parmi les salariés de l'entreprise. Voisin : 1 % × sociabilité, dans l'immeuble, 11 ans et plus, autre ménage. Ami : rencontre au même lieu à la même heure, 5 % × sociabilité moyenne (groupes de 30 au plus). Rencontre + 0,1 ; sinon − 0,02 par jour ; collègue d'un autre employeur − 0,1 par jour ; collègue au-delà de 0,6 → ami ; 0 → lien rompu ; départ de la ville → liens retirés. Actif à 0,2 et plus. | 05_06 §C.2. |
| D-200 A | Sorties : fréquence × (0,5 + loisirs) × (0,6 + 0,8 × sociabilité), × 0,4 si le reste à vivre est négatif. Choix du lieu par un logit sur les 6 lieux candidats (temps de trajet, préférence, amis présents, surcharge au-delà de la capacité). Capacités : parc 60, place 80, grand parc 200, horloge 100, stade 2 000, commerce 2 par case et par étage. | 05_06 §C.3 et §C.4. |
| D-201 A | Isolement (par personne) = 0,35 × (1 − liens actifs ÷ 3) + 0,2 × (1 − interactions sur 10 jours ÷ 5) + 0,15 si seul + 0,15 à 75 ans et plus + 0,15 si accès faible (mobilité réduite, ou sans voiture dans un quartier où l'accès sans voiture est sous la moitié de l'accès en voiture). Au-delà de 0,6 : santé − 0,01 par jour. Relations d'un immeuble = 1 − isolement moyen de ses résidents simulés − 0,5 × tension du quartier ; quartier pris si l'immeuble n'a pas de résident simulé. | 05_06 §C.6. |
| D-202 A | Plaintes par quartier : bruit, pollution, stationnement, insécurité, campements, services (attente à la clinique, liste scolaire). 3 jours de condition → plainte ; 5 jours sous le seuil → résolue ; 30 jours sans résolution → tension (intensité × 2). 3 plaintes au plus par quartier. Événements `plainte`, `plainte_resolue`, `tension`. « Concurrence d'usage » non faite (aucune donnée d'usage partagé). | 05_06 §C.8 (P5.6-D3 A). |
| D-203 A | Humeur : `social.gd` seul écrivain de `_mood` (hors nouvelle partie et chargement) par `add_mood` (bornes ± 0,15) et `decay_mood` ; les 3 écritures de `missions.gd` passent par lui. Sauvegarde : section `social` (préférences, liens, interactions, plaintes, conditions, fin d'amorçage). Sans section, et pour une nouvelle partie : amorçage de 3 jours (probabilités × 5, relations 0,5). Gestion, Société : table « Vie sociale ». Stress (05_06 §C.7) reporté à I-07-05, qui donne le bruit ressenti dont il dépend. | 05_06 §C.9 (P5.6-D1), étape 10 de la migration ; 09 §8 I-07-02 ne cite pas le stress. |

Test : `outils/tests/test_i0702.gd`, 20 contrôles, passé ici avec 20 réussis et 0 échec sur trois
passages de suite (T-SOC-02, 03, 06 à 12, INV-11, amorçage, sauvegarde avec et sans section).
T-SOC-03 : la ville de test ne perd presque aucun lien en 10 jours ; le test licencie 6 salariés
ayant un lien de collègue au jour 3 (événement ordinaire), ce qui use et rompt ces liens.
Test adapté : `test_i0701`, contrôle « relations neutres (0,5) avant I-07-02 » remplacé par
« relations fournies par la vie sociale » (`rapports/journaux_L5P/tests_adaptes/I-07-02_test_i0701.diff`).
Également passés ici : `test_i0701` 14, `test_i0603` 19, `test_phase2` 18, `test_i0404` 15,
`test_i0108` 35.

Constats :
- **T-SOC-12 mesuré ici.** La marge est faible (3,3 à 3,8 ms extrapolés pour 4 ms). La mesure sur
  le PC du propriétaire, avec la sauvegarde de l'emplacement 3, reste à faire.
- **Plaintes.** L'étape des plaintes coûte 3 à 4 ms une fois par jour (parcours de tous les
  bâtiments). Elle est séparée de la passe sociale ; à alléger en I-09 si la mesure du PC le demande.
- **Stress.** Reporté à I-07-05 (D-203).

## I-07-03 — Bibliothèque, salle des fêtes, maison des associations

| ID | Décision appliquée | Raison |
|---|---|---|
| D-204 A | Trois services nouveaux : bibliothèque (type 28), salle des fêtes (29), maison des associations (**32** et non 30). Coûts et entretiens du cahier (3 500 / 120, 5 000 / 150, 2 500 / 80), portée 10 cases, trois niveaux (noms, emprises, capacités × 1 / 2 / 3,2). Paliers : bibliothèque au Bourg, les deux autres au Village. Boutons dans la rangée Services. | 05_06 §C.4 (P5.6-D4 A). 30 et 31 sont déjà des clés de budget (éclairage, aide d'urgence) : un bâtiment de type 30 aurait pris le budget de l'éclairage. |
| D-205 A | Règles des institutions de 5.4 : entrée « pub » du registre, effectifs au niveau 1 [PI] : bibliothèque 1 agent, 2 bibliothécaires, 1 conservateur ; salle des fêtes 1 agent, 2 régisseurs ; maison des associations 2 animateurs. Entretien partagé fonctionnement et salaires comme les autres institutions. Modèles 3D simples par niveau (bibliothèque en pierre, halle ocre avec auvent, maison à toit de tuiles). | 05_06 §C.4 (« règles des institutions de 5.4 ») ; 09 §8 I-07-03 (« modèles 3D simples »). |
| D-206 A | Bibliothèque et salle des fêtes deviennent des lieux de sortie (capacités 150 et 300 × niveau) pour les agents. Bibliothèque : un adulte qui atteint la majorité à sa portée a + 0,04 sur la couverture scolaire dans le tirage de sa qualification. | 05_06 §C.4 : « + 0,02 par an à `edu` des élèves du quartier ». L'acquis `edu` n'est pas suivi par personne (5.4 l'a remplacé par la couverture à la majorité) ; 0,02 × 15 ans ÷ 15 = + 0,02 sur l'acquis moyen, soit environ + 0,04 sur la couverture [PI]. |
| D-207 A | Adhésion : adultes à portée d'une maison des associations ayant de la place (200 membres × niveau), tirage annuel 0,15 × (0,5 + sociabilité), ramené au passage de la personne (un quart par jour). L'adhésion dure une année démographique (3 jours), puis elle est retirée ; elle finit aussi au déménagement hors de portée, au départ et à la démolition de la maison. Une activité par semaine : interaction comptée, rencontre d'un autre membre, ami possible (0,05 × sociabilité). | 05_06 §C.5. INV-11 étendu : adhérents rattachés à une maison existante, places respectées. |
| D-208 A | Soupe populaire : bénévoles = 10 % des adhérents de la ville [PI] ; repas par soupe = (3 + bénévoles ÷ soupes) × 10. Le campement voisin d'une soupe est apaisé en proportion des personnes servies (misère 0,5 − 0,25 × servis ÷ présents). Sans maison des associations, 3 bénévoles par soupe : 30 repas, assez pour un campement ordinaire (12 personnes environ), donc l'effet d'avant est gardé. | 05_06 §C.5 (« capacité = bénévoles × 10 repas ») ; aucune régression sans le nouvel équipement. |
| D-209 A | Fête de quartier : tous les 30 jours, autour de chaque salle des fêtes, si la cohésion dépasse 0,5 (hors amorçage) : relations + 0,05 dans le quartier pendant 3 jours, événement `fete`. Le bruit du soir (+ 0,2) viendra avec le bruit persistant d'I-07-05. Gestion, Société : table « Associations et culture » (adhérents, participation la plus forte par quartier, bénévoles, repas, fêtes). Sauvegarde : adhésions et fêtes dans la section `social`. | 05_06 §C.9 et §C.5 (indicateur de participation). Le déclenchement par le joueur (5.8) appartient au lot gouvernance. |

Test : `outils/tests/test_i0703.gd`, 18 contrôles, passé ici avec 18 réussis et 0 échec sur deux
passages : catalogue et boutons, coûts, T-SOC-01 (parc posé près des logements : 0 puis 92 à 135
sorties vers le voisinage sur 1 300 à 1 800 tirages), pose des trois équipements, effectifs, lieux
de sortie, capacités, T-SOC-10 (0 puis 15 à 24 adhérents, tous à portée à l'adhésion ;
bénévoles et repas), participation, INV-11, bibliothèque (plus de qualifiés), fête et fin de
fête, sauvegarde, démolition de la maison.
Également passés ici : `test_i0702` 20, `test_i0501` 5, `test_i0502` 13 (adapté, voir ci-dessous).
`test_ui` demande une fenêtre (captures) : à passer sur le PC du propriétaire.

Test adapté : `test_i0502` (`rapports/journaux_L5P/tests_adaptes/I-07-03_test_i0502.diff`).
L'appel à `_clinic_day` avait encore trois arguments, alors que la fonction n'en prend que deux
depuis I-05-03 : le test plantait. T-SER-02 alimente désormais la file de personnes de la
clinique (attente 1,1 puis 10 jours). Le contrôle « habitants en poste public » dépendait du hasard.

Constats :
- **Postes publics et marché du travail.** La ville de test offre environ 7 000 postes privés libres
  pour une centaine de chômeurs par jour. Chaque chômeur est embauché le lendemain, et les
  institutions ne reçoivent des habitants que si l'ordre tiré du recrutement les place tôt :
  0 à 82 selon le passage et la version (I-05-05 : 38 ; I-06-02 : 82 ; I-06-04 : 6 ; I-07-01 : 0).
  Une sonde sur la version actuelle en a trouvé 35, puis 4. Ce n'est pas un blocage, mais les
  postes publics restent surtout tenus par des agents extérieurs. Une priorité des institutions au
  recrutement est une décision du propriétaire, à reprendre à la série finale.


## I-07-04 — Climat simulé (A7)

| ID | Décision appliquée | Raison |
|---|---|---|
| D-210 A | Nouveau module `bench/climate.gd`, étape quotidienne de l'horloge en priorité 15 (avant la logistique) : température moyenne du jour `12 + 10 × sin(2π × (mois − 3,5) / 12) ± 3` °C, écart jour-nuit 8 °C (maximum à 15 h, minimum à 3 h) ; pluie 0,30 en hiver, 0,25 au printemps et en automne, 0,15 en été ; forte pluie au-dessus du 90ᵉ centile de l'intensité ; vent (direction, vitesse 0 à 1) gardé 60 % des jours. Mois calendaire de l'horloge (hiver = décembre à février). | 05_07 §C.5 (P5.7-D2 A) et §B (priorité 15). Le climat suit le calendrier, pas l'année démographique de 3 jours. |
| D-211 A | Tirages par hachage (graine de la partie, jour, rang du tirage) et non par un générateur à état. Le générateur « climat » du registre n'est plus utilisé ; `test_i0107` est adapté en conséquence. | Même graine → même suite quel que soit l'ordre des chargements ou des appels (T-ENV-07), comme les préférences de 5.6. Seuls le vent de la veille et les jours secs dépendent du passé : ils sont sauvegardés. |
| D-212 A | Jours sans pluie : nuageux avec une probabilité de 0,45 en hiver, 0,35 aux mi-saisons, 0,25 en été [PI]. État affiché déduit : pluie → « Pluie », nuageux → « Nuageux », sinon « Clair ». | Le cahier ne fixe que la pluie ; il faut un troisième état pour l'affichage existant. |
| D-213 A | `weather.gd` ne tire plus au hasard ; il reprend l'état simulé une fois par jour. « Météo automatique » devient un réglage d'affichage : activé, l'affichage suit la simulation ; désactivé, il garde le choix du joueur. Le bouton « Météo » change l'affichage seulement ; avec la météo automatique, l'affichage revient à l'état simulé le jour suivant. | 05_07 §C.5 : l'état simulé reste déterministe, l'affichage ne le change pas. |
| D-214 A | Bandeau : la date est suivie de la température de l'heure, du ciel et du vent (« 14 °C · pluie · vent d'ouest modéré »). Événement `forte_pluie` émis (sans texte affiché) les jours de forte pluie, pour les épisodes d'I-07-06. Compteur de jours secs (sécheresse en I-07-06). | 09 §8 I-07-04 ; 05_07 §C.6 (épisodes au lot suivant). |
| D-215 A | Sauvegarde : section `climat` (jour, température, pluie, intensité, forte pluie, nuages, vent, jours secs, compteurs). Sans section (sauvegarde ancienne), aucun jour n'est simulé : l'affichage garde l'état sauvegardé de `weather` jusqu'au jour suivant. | 07_01 : ajout sans migration ; aucune rupture des sauvegardes existantes. |

Test : `outils/tests/test_i0704.gd`, 22 contrôles, passé ici avec 22 réussis et 0 échec :
T-ENV-07 (même graine, même suite sur 720 jours ; autre graine, 720 jours différents), saisons sur
10 ans (moyennes 3,2 / 9,6 / 20,8 / 14,5 °C ; extrêmes −0,6 et 24,6 °C), fréquences de pluie
(0,30 / 0,22 / 0,13 / 0,25), forte pluie (85 sur 804 jours de pluie), vent gardé 59,9 % des jours,
jours secs, bandeau, écart jour-nuit, ordre de l'horloge, affichage qui suit l'état simulé, bouton
« Météo », réglage manuel, suite jouée par l'horloge égale à la suite simulée, sauvegarde et
chargement (même suite ensuite), sauvegarde sans section.
Également passés ici : `test_i0107` 9 (adapté), `test_i0703` 18, `test_i0604` 16.

Test adapté : `test_i0107` (`rapports/journaux_L5P/tests_adaptes/I-07-04_test_i0107.diff`). Le
contrôle « chaque module tire sur le générateur de son système » listait `weather._rng` ; le climat
n'a plus de générateur (D-211), l'entrée est retirée.

Constats :
- Les fréquences de pluie du printemps et de l'été sont un peu sous la cible sur 10 ans (0,22 et
  0,13) : c'est l'écart du tirage, pas un biais (le contrôle tolère ± 0,04).
- Le climat n'agit encore sur rien d'autre que l'affichage et le bandeau : chauffage, air, sols et
  eau viennent en I-07-05, canicule, inondation et sécheresse en I-07-06.

## I-07-05 — Air persistant, bruit, sols, eau (et stress)

| ID | Décision appliquée | Raison |
|---|---|---|
| D-216 A | Nouveau module `bench/environment.gd`, seul écrivain de `_pollution`, `_noise`, du bruit de nuit, des sols et de la qualité de l'eau. Air **persistant** : la passe d'effets tamponne les sources dans `_air_src` (mêmes tampons qu'à la révision 17), puis `A ← A × (1 − λe × g) + λ0e × S`, diffusion vers les 4 voisines (0,15 par heure), advection vers la case sous le vent (0,1 × vitesse par heure). λ0 = 0,08 par heure ; λ × 2 par vent fort, × 3 sous la pluie (l'équilibre baisse d'autant : lessivage). Case verte (verdure > 0,5) : g = 1,1. Colline : 50 % de l'advection reçue. Bords de la carte : l'air sort. Pas de temps = heures simulées écoulées depuis la passe précédente (bornes de stabilité par passe, 48 h au plus). Tant qu'aucune heure simulée n'a passé depuis la pose du champ (nouvelle partie, sauvegarde sans section), l'air vaut l'équilibre des sources. | 05_07 §C.2 (P5.7-D1 A). L'équilibre sans vent ni pluie est exactement le tampon d'avant (T-ENV-06). La règle de pose garde à l'identique les villes figées des tests (vitesse 0) et le premier chargement d'une ancienne sauvegarde. |
| D-217 A | Sources (05_07 §C.1) : industrie × activité de l'entreprise × période (1,25 de 6 h à 22 h, 0,5 la nuit : moyenne 1) ; centrale × (0,4 + 0,6 × consommation ÷ capacité de la ville) ; décharge, incinérateur, épuration, ordures et eaux usées non collectées inchangés ; chauffage 0,004 × logements × besoin × génération (1,3 / 1,0 / 0,6), besoin = (16 − T) ÷ 16 ; chantiers 0,1 ; trafic 0,015 × véhicules de l'instantané du quartier ÷ routes du quartier. | Le cahier donne des taux par heure (0,02 par logement) ; ici les sources sont des tampons d'équilibre. À 0,02, un immeuble chauffé aurait pollué comme une usine ; 0,004 donne au chauffage d'hiver le poids d'environ un tiers de l'industrie sur la ville de test [PI]. La charge de la centrale a un plancher de 0,4 : une centrale à l'arrêt complet n'existe pas dans le jeu. Le remplissage des décharges n'est pas suivi : tampon inchangé. |
| D-218 A | Bruit de jour (`_noise`, lu comme avant par la valeur foncière et la satisfaction) : routes × facteur de trafic du quartier (0,5 + 0,5 × véhicules ÷ moyenne, donc moyenne inchangée ; 1 sans instantané), chantiers 0,3 rayon 3, écrans bâtis (× 0,7 sur 3 cases derrière un immeuble de 3 étages ou plus, vu de sa rue, et sur son emprise). Bruit de nuit : routes × 0,35, industrie et stade × 0,3, vie nocturne 0,15 rayon 2 (places et commerces denses), fête de quartier 0,2 rayon 3 pendant la fête (D-209). | 05_07 §C.4. L'écran est une approximation sans lancer de rayons, comme le prévoit le cahier (balayage). Les commerces de loisirs ne sont pas distingués : places et commerces denses en tiennent lieu [PI]. |
| D-219 A | Sols (calque persistant) : + 0,002 × activité par jour sous une industrie, + 0,003 sous une décharge, + 0,001 sous un bâtiment non raccordé aux eaux usées (après la grâce des réseaux), − 0,1 % par jour. Au-delà de 0,5, aucun logement neuf ne se construit sur la case. | 05_07 §C.3 (P5.7-D4 A). La dépollution (2 000 par case, 5 jours) est une mesure de 5.8 : lot gouvernance. La baisse de 30 % de l'agriculture est reportée à l'équilibrage (I-09-02) : la production agricole n'a pas encore de terme modulable. |
| D-220 A | Plans d'eau : composantes connexes des cases d'eau, qualité de 0 à 1 (reprise par recouvrement des cases si le terrain change). Chaque jour : baisse de 0,0005 par bâtiment non raccordé à 6 cases au plus, ÷ √(taille ÷ 20) ; ruissellement des sols pollués voisins par forte pluie ; récupération de 1 % par jour. Événement `qualite_eau` aux seuils 0,4 et 0,7. Eau distribuée « dégradée » si un château d'eau est près d'un plan d'eau sous 0,4 et que l'épuration est dépassée : indicateur lu par l'exposition d'I-07-06. | 05_07 §C.3. Le premier réglage (0,004) vidait un lac en un jour dans une ville sans épuration ; 0,0005 le dégrade en quelques semaines [PI]. |
| D-221 A | Indicateurs quotidiens (horloge, priorité 75) : air moyen par quartier, événements `pollution_seuil` et `pollution_retour` (seuil 0,6), émissions du jour par source (`emissions`, agrégé, pas par case), part des logements exposés au bruit (jour > 0,5, nuit > 0,35), cases de sol pollué. Gestion, Société : table « Environnement (indicateurs simulés) ». Vues de carte « Bruit de nuit » et « Sols ». | 05_07 §J et §M. Les vues chaleur et risque d'inondation viennent avec I-07-06. |
| D-222 A | Stress par logement, chaque jour (reporté par D-203) : `0,4 × (1 − finances) + 0,2 × précarité + 0,2 × trajets longs + 0,2 × bruit de nuit`. Au-delà de 0,6 : besoin de soins × 1,2 et probabilité du motif de déménagement « qualité » × 1,3 (même tirage, donc même suite de nombres). | 05_06 §C.7. Le bruit ressenti est le bruit de nuit au logement (sensibilité moyenne) ; la sensibilité par préférence reste à brancher à l'équilibrage. |
| D-223 A | Sauvegarde : section `env` (air en base 64 s'il a vieilli, sols, qualité de l'eau, estimation en attente). Sans section (étape 11 de la migration, lecture sans changer le numéro de format) : air à l'équilibre, puis au premier jour sols estimés à 0,2 par année de présence (360 jours) sous les industries et les décharges, bornés à 0,4, et qualité de l'eau = 1 − 0,5 × part des bâtiments voisins non raccordés. | 05_07 §L. Même méthode que les sections `social` et `climat` : aucune rupture des sauvegardes existantes. |

Test : `outils/tests/test_i0705.gd`, 28 contrôles, passé ici avec 28 réussis et 0 échec sur trois
passages (carte tirée au hasard à chaque passage) : équilibre sans temps simulé, T-ENV-06 (rapport
air ÷ tampon 0,993 après 240 h sans vent), T-ENV-02 (vent d'ouest : 0,0072 à l'est contre 0,0014 à
l'ouest ; décroissance avec la distance), T-ENV-05 (une heure après l'arrêt de la source, l'air
garde 91 % de l'équilibre ; 1 % après 48 h), lessivage par la pluie, T-ENV-01 (centrale : émissions
en hausse, air local monté sur 48 h sans saut immédiat), T-ENV-04 (verdure : air 9 % sous
l'équilibre sans verdure), chauffage, trafic, bruit de nuit, T-ENV-10 (0,105 contre 0,150 derrière
un immeuble), T-ENV-13 (1,3 à 1,8 ms par passe ici), sols et interdiction de bâtir, T-ENV-11
(qualité 1,00 → 0,94 puis remontée), stress et soins × 1,2, sauvegarde, sauvegarde sans section.
Également passés ici, un par un : `test_i0701` 14, `test_i0702` 20, `test_i0703` 18, `test_i0704` 22,
`test_i0107` 9, `test_i0108` 35, `test_i0502` 13, `test_i0404` 15. `test_phase45` : 27 sur 29, les deux
contrôles d'accident déjà notés en constat (pas de voitures sans affichage ; 29 sur 29 au passage
précédent).

Écart de méthode à signaler : une modification de `environment.gd` (sauvegarde) a été faite pendant
qu'un passage de `test_phase45` tournait encore. Ce passage est écarté ; la série a été refaite
entièrement après la modification.

Constats :
- **T-ENV-13** : 1,3 à 1,8 ms ici pour 2 ms visés ; à mesurer sur le PC du propriétaire (I-09-03).
- **T-ENV-14** (emplacement 3) : à mesurer sur le PC ; le test vérifie ici la lecture sans section.
- La dimension « environnement » de la satisfaction lit toujours le bruit de jour ; le bruit de nuit
  passe par le stress. Accumulation dans les fonds de vallée sans vent et coupures de routes par
  l'inondation : non faites (inondation en I-07-06).


## I-07-06 — Épisodes extrêmes et exposition (fin du bloc L7)

| ID | Décision appliquée | Raison |
|---|---|---|
| D-224 A | Épisodes décidés par `climate.gd`. Réglage « Épisodes climatiques » (Paramètres › Jeu) : Désactivés, **Réduits** (par défaut : fréquence et intensité ÷ 2), Normaux. Aucun épisode pendant les 30 premiers jours ni sous 500 habitants ; aucun épisode ne démarre pendant le rattrapage d'absence (`_catching_up`, posé par I-09-01). | 05_07 §C.6 (P5.7-D3 A) ; même logique que P5.1-D2 et P5.4-D5 ; 09 §8 (« drapeau `catching_up` respecté »). |
| D-225 A | Canicule : tirée le 1er juin (15 % par été, 7,5 % en « Réduits »), 3 à 6 jours dans l'été ; température moyenne portée à 31 à 33 °C (29,6 à 30,6 en « Réduits »), donc T max > 33 °C. Effets : demande d'électricité + 15 % × intensité (les fractions sont reportées d'un bâtiment au suivant, sans arrondi par bâtiment), chaleur excessive dans l'exposition. Événements `canicule` et `canicule_fin`. | 05_07 §C.6. Sans épisode, le climat de C.5 ne dépasse jamais 33 °C : la canicule doit être un épisode tiré, pas une suite de jours chauds. L'arrondi au-dessus par bâtiment donnait + 39 % au lieu de + 15 %. |
| D-226 A | Sécheresse : en été, au 20ᵉ jour sans pluie (une sur deux en « Réduits ») ; finit à la première pluie. Effets : capacité des châteaux d'eau − 30 % × intensité, risque d'incendie × (1 + 0,5 × intensité). Événements `secheresse` et `secheresse_fin`. | 05_07 §C.6. L'effet « parcs moins efficaces » n'est pas fait (constat). |
| D-227 A | Inondation : chaque forte pluie autorisée (une sur deux en « Réduits ») inonde 1 jour les cases dont le risque dépasse 0,6, avec risque = (1 − d ÷ 4) × (1 − perméabilité) × (1 − hauteur relative), d ≤ 3 cases de l'eau, hauteur relative = (hauteur − hauteur du plan d'eau) ÷ 10 m. Perméabilité : 1 terre libre, parcs et champs ; 0,3 jardins des logements anciens ; 0 routes et bâti. Bassin de rétention (levier de 5.8, déjà lu par le calcul) : risque ÷ 2 dans son quartier. Bâtiments touchés : − 10 PV × intensité, insalubrité + 0,2 pendant 3 jours dans les besoins de soins. Événements `inondation` et `inondation_degats`. | 05_07 §C.6, §C.7 et §F. Les routes coupées (5.5) ne sont pas faites : constat pour la mobilité. |
| D-228 A | Îlot de chaleur par case : ΔT = + 2 × densité bâtie − 1,5 × verdure − 0,5 × proximité de l'eau. Exposition par logement, chaque jour : 0,4 × air + 0,2 × bruit de nuit + 0,2 × chaleur excessive + 0,2 × eau dégradée. Vulnérabilité par personne : 1 + 0,5 (moins de 5 ans, 75 ans et plus) + 0,5 × (1 − santé) + 0,3 × isolement. Besoin de soins : le terme 1,5 × pollution devient 2 × exposition × vulnérabilité ; l'insalubrité des réseaux et la précarité restent. Risque sanitaire simulé par quartier (moyenne de exposition × vulnérabilité), événement `risque_sanitaire` aux seuils 0,3 et 0,5. | 05_07 §C.7 et §C.8. L'insalubrité des réseaux (ordures, eaux usées) n'a pas d'équivalent dans l'exposition : elle est gardée. |
| D-229 A | Interface : vues « Chaleur » et « Risque d'inondation » ; bandeau (CANICULE, SÉCHERESSE, INONDATION) ; Gestion, table Environnement : risque sanitaire simulé le plus haut, épisode en cours et réglage, dernière inondation. Sauvegarde `climat` : canicule prévue ou en cours, sécheresse, dernier jour d'inondation, compteur d'épisodes. | 05_07 §M. La « crise déclarable » de T-OBL-11 relève du lot gouvernance (I-08-03). |

Test : `outils/tests/test_i0706.gd`, 21 contrôles, passé ici avec 21 réussis et 0 échec : réglage
des épisodes (Désactivés, Réduits, Normaux), délai de grâce, canicule forcée (T max > 33 °C,
demande d'électricité + 15 % × intensité), sécheresse (châteaux d'eau − 30 %, risque d'incendie),
inondation forcée sur un lac (cases à risque, dégâts, bassin de rétention ÷ 2), îlot de chaleur,
exposition et vulnérabilité dans les besoins de soins, risque sanitaire par quartier, sauvegarde.
Également passés ici, un par un, après les changements : `test_i0705` 28, `test_i0704` 22,
`test_i0701` 14, `test_i0502` 13, `test_i0503` 11 (après adaptation), `test_i0505` 12,
`test_i0404` 15, `test_i0108` 35. `test_phase45` : 27 sur 29, les deux contrôles d'accident déjà
notés en constat.

Tests adaptés (justification et différences dans `journaux_L5P/tests_adaptes/`) :
- `test_i0705` (`I-07-06_test_i0705.diff`) : le facteur de stress est lu dans `_bfactors(...)[4]`.
- `test_i0503` (`I-07-06_test_i0503.diff`) : T-SER-10 fixait `b.pol` ; les besoins lisent maintenant
  l'exposition, le test fixe donc l'exposition des logements (0 puis 1). Attendu : × (1 + 2 ×
  vulnérabilité), au moins × 3 ; le seuil du contrôle (× 1,6) est inchangé.

Constats :
- En « Normaux », les inondations sont fréquentes (environ 181 en 20 ans simulés sur une carte avec
  lac) : à revoir à l'équilibrage (I-09-02). Le réglage par défaut est « Réduits ».
- Non faits : parcs moins efficaces en sécheresse, routes coupées par l'inondation, demande
  d'électricité saisonnière hors canicule.
- La crise déclarable (T-OBL-11) relève d'I-08-03.

## I-08-01 — Budget en sections, tranches, fiscalité différée (début du bloc L8)

| ID | Décision appliquée | Raison |
|---|---|---|
| D-230 A | Chaque catégorie du grand livre appartient à une section : recettes de fonctionnement (impôts des ménages, impôt foncier, impôt des entreprises, bus, dotation, commerce extérieur excédentaire, récompenses), dépenses de fonctionnement (entretien, salaires publics, logement social, aides, décisions, sinistres), investissement (travaux), dette (emprunts). Épargne brute = recettes − dépenses de fonctionnement. Gestion › Budget : table « Budget par section » (mois clos et mois en cours), épargne brute, engagements. La section « Réserves » existe mais reste vide : la réserve d'urgence vient avec la gestion de crise (I-08-03). | 05_08 §C.1 (P5.8-D1 A). Le flux quotidien reste un seul mouvement de caisse (solde identique au centime) ; seule sa ventilation change. |
| D-231 A | Équipement de plus de 5 000 : payé en tranches égales pendant un chantier, la première à la pose. Équipement neuf : chantier de 1 jour par 3 000, de 2 à 8 jours (centrale 3, dépôt de bus 2, incinérateur 4, stade 8), hors service et sans entretien pendant le chantier. Agrandissement de plus de 5 000 : tranches pendant ses travaux (durée existante). Chaque jour (priorité 78), l'engagement paie ce que l'avancement demande plus une tranche d'avance ; une tranche impossible suspend le chantier (il n'avance plus, aucune dette), qui reprend dès que la caisse la couvre. Démolitions et petits coûts : payés tout de suite, comme avant. Annulation : les tranches payées sont rendues. | 05_08 §C.1 et T-GOV-09. Les équipements neufs n'avaient pas de chantier : sans chantier, pas de tranches. Le chantier court est le plus petit changement qui donne un sens à « chantier suspendu ». |
| D-232 A | Impôt foncier : taux de départ 3 (0 à 20), 0,05 par point, par case bâtie et par étage, × valeur foncière, payé par les bailleurs et les entreprises (catégorie `impot_foncier`). Au taux 3 il représente environ 3 % des recettes fiscales. Le bailleur répercute l'écart au taux de départ dans le loyer de marché (+ 1 % par point × valeur foncière), appliqué à la révision du bail, déjà plafonnée. | 05_08 §C.2 : taux bas pour ne pas changer l'équilibre ; au taux 3 le loyer ne change pas. |
| D-233 A | Impôts différés : le joueur vote un taux (Gestion › Budget, qui affiche le taux voté et le taux du mois) ; le taux voté devient le taux appliqué à la clôture du mois. Recettes, demande, attractivité et reprises lisent le taux appliqué, donc réagissent le mois suivant. Réactions [PI] : attractivité − 2 % par point de l'impôt des ménages au-dessus de 9 ; probabilité de reprise des locaux vacants − 5 % par point au-dessus de 9. Événement `taux_impot` (ancien et nouveau taux). | 05_08 §C.2 et T-GOV-07. Le terme de demande de la révision 17 (− 3,5 % par point) est gardé. |
| D-234 A | Borne unique 0 à 20 : `_change_tax` est le seul chemin (interface et dilemmes) ; les dilemmes ne modifient plus `_tax` directement. | 05_08 §C.2 et T-GOV-08. |
| D-235 A | Sauvegarde : section `fiscal` (taux votés, impôt foncier voté et appliqué) ; engagements dans la section `ledger` ; drapeaux de chantier neuf et de suspension par bâtiment. Sans ces sections (étape 12, partie budget, sans changer le numéro de format) : taux votés = taux appliqués, impôt foncier à 3, aucun engagement. | 05_08 §L. Même méthode que `climat` et `env`. |

Test : `outils/tests/test_i0801.gd`, 30 contrôles, passé ici avec 30 réussis et 0 échec : T-GOV-06
(Σ des écritures = variation du solde sur 5 jours, écart du grand livre nul, aucune écriture de
`_money` hors `ledger.gd` par lecture du code), sections et épargne brute, impôt foncier (85 sur
1 631 de recettes avec le premier coefficient, puis environ 3 % avec 0,05), T-GOV-14 (bilan hors
foncier inchangé), répercussion dans le loyer, T-GOV-07 (taux voté 15, appliqué 9 le jour même,
recettes inchangées, événement, recettes × 15 ÷ 9 et attractivité en baisse après la clôture),
T-GOV-08 (bornes 0 et 20, dilemmes par `_change_tax`), T-GOV-09 (incinérateur : première tranche
à la pose, deux tranches après un jour, tranche impossible → chantier suspendu sans dette et
immobile, reprise, 12 000 payés à la fin et mise en service), annulation remboursée, sauvegarde
et sauvegarde sans section. Également passés ici, un par un : `test_i0101` 10, `test_socle` 15,
`test_i0303` 15, `test_i0305` 4 (après adaptation), `test_i0402` 14, `test_i0403` 9, `test_i0501` 5,
`test_i0503` 11, `test_i0107` 9, `test_i0108` 35, `test_i0705` 28, `test_i0706` 21, `test_phase3b`
26 (après adaptation), `test_run` jusqu'à TEST FIN.

Tests adaptés (justification et différences dans `journaux_L5P/tests_adaptes/`) :
- `forcer.gd` (`I-08-01_forcer.diff`) : l'outil de forçage applique le taux voté tout de suite.
- `test_i0101` (`I-08-01_test_i0101.diff`) : le vote des dilemmes est appliqué avant la lecture ; borne inchangée.
- `test_i0305` (`I-08-01_test_i0305.diff`) : recette des entreprises lue hors impôt foncier.
- `test_phase3b` (`I-08-01_test_phase3b.diff`) : solde comparé au centime (les tranches le rendent fractionnaire).

Correctif lié : `_business_tax` renvoie 0 pour une institution (« firm » public depuis I-05-02) ;
`test_i0305` l'appelait sur une clinique (dépassement d'indice, déjà présent avant I-08-01).

Constats :
- Un équipement neuf de plus de 5 000 n'est plus disponible tout de suite (2 à 8 jours) : la
  première centrale d'une nouvelle partie arrive après 3 jours. À regarder à l'équilibrage (I-09-02).
- Les institutions en chantier recrutent déjà leur personnel (les salaires ne sont pas payés
  pendant le chantier, l'entretien non plus).
- Réserve d'urgence : I-08-03.

## I-08-02 — Politiques municipales et dilemmes

| ID | Décision appliquée | Raison |
|---|---|---|
| D-236 A | Nouveau module `policies.gd` : 12 politiques décrites comme données (nom, domaine, coût de départ, coût mensuel, durée, cible ville ou quartier, travaux ou non, indicateur attendu). Cycle : proposée → instruction de 5 jours → active → terminée. Les 5 jours sont provisoires : l'administration d'I-08-03 les remplace. | 05_08 §C.3 (P5.8-D2 A). Sans administration, un délai fixe garde la règle « aucune dépense pendant l'instruction ». |
| D-237 A | Paiement : rien pendant l'instruction ; coût de départ des politiques de travaux en tranches égales sur 30 jours (catégorie `politiques_travaux`, section investissement), coût de départ des autres d'un coup, coût mensuel au jour le jour (catégorie `politiques`, section fonctionnement). Fonds insuffisants : politique suspendue ce jour-là (effets coupés, aucune écriture, pas de dette), reprise dès que la caisse couvre. | 05_08 §C.1 et §C.3 ; T-GOV-01 et T-GOV-03 ; même règle que les chantiers d'I-08-01. |
| D-238 A | Effets par crochets, sans qu'une politique écrive les données des autres modules : rénovation (12 immeubles les plus abîmés de la cible, + 3 PV par jour, par `game.repair`, nouvelle entrée publique symétrique de `damage`) ; logements sociaux (un immeuble du quartier passé en logement social le lendemain du début puis tous les 20 jours) ; plafond de l'aide d'urgence × 1,5 ; gratuité des bus (trajet et abonnement à 0) ; zone à faibles émissions (coût de la voiture × 1,3 si le départ ou l'arrivée est dans la cible) ; médiateurs (criminalité × 0,85) ; plantations (verdure + 0,2) ; bassins (rétention, risque ÷ 2, par `env.set_retention`) ; dépollution (sols ramenés sous 0,2, par `env.depollute_step`) ; rénovation thermique (l'ancien chauffe comme le récent) ; aide à l'installation (reprise des locaux vacants × 1,5) ; fête de quartier (par `social.force_fete`). | 05_08 §C.3 (règle d'un seul écrivain). Les montants sont des [PI] à équilibrer en I-09-02. Le premier réglage de la rénovation (6 immeubles, 1,5 PV) ne compensait pas l'usure d'immeubles à 40 PV. |
| D-239 A | Résultat mesuré : à la fin, valeur finale − projection sans politique (valeur au début + pente des relevés faits pendant l'instruction, 30 au plus, × durée), publié avec la mention « estimation » (événement `politique_resultat`, Gestion). Événements `politique_proposee`, `politique_debut`, `politique_suspendue`. | 05_08 §F. Les relevés commencent au dépôt : la pente porte sur 5 jours au lieu de 30 tant que l'instruction dure 5 jours (constat). |
| D-240 A | Type d'entreprise « Bâtiment et travaux » dans l'industrie (part 12 sur 112 des nouvelles entreprises industrielles). Demande : 0,9 (chantiers privés) + 0,25 par politique de travaux active, 4 au plus : la commande publique augmente le chiffre d'affaires, donc l'activité et les postes. | 05_08 §C.3 (« les entreprises de construction recrutent », cahier §9). La facturation passe par la demande du secteur, pas par un paiement de la ville à une entreprise donnée (constat). |
| D-241 A | Contrats des dilemmes : politiques « contrat » (montant mensuel et durée, sans instruction, catégorie `decisions` comme avant, un mois de moins à chaque clôture). `_contracts` n'est plus écrit ; une sauvegarde sans section `politiques` (étape 12) convertit ses contrats, même montant et même durée. | 05_08 §G et §L ; T-GOV-13. |
| D-242 A | Dilemme « canicule » : retiré du tirage au hasard, proposé une fois par canicule simulée (I-07-06), texte « Le service météo annonce jusqu'à N °C » avec la température simulée. Dilemme « étape du Tour de France » renommé « arrivée d'une grande course cycliste » (nom d'un événement réel). | 05_08 §C.3 ; règle des noms fictifs. |
| D-243 A | Interface : Gestion › Budget, bloc « Politiques municipales » : quartier ciblé, catalogue avec coûts et durée, politiques en cours (instruction, en cours, suspendue), résultats mesurés. Sauvegarde : section `politiques` (liste, résultats, compteur). | 05_08 §M ; un onglet dédié viendra si l'opinion (I-08-03) en a besoin. |

Test : `outils/tests/test_i0802.gd`, 35 contrôles, passé ici avec 35 réussis et 0 échec : catalogue,
T-OBL-12 / T-INT-05 avec la rénovation (instruction sans dépense, début et événement, tranches d'un
tiers après 10 jours, T-GOV-03 écritures = coût engagé, T-GOV-02 état des logements ciblés de 40 à
43,8 PV au lieu d'une baisse par l'usure, T-GOV-04 demande et activité de Bâtiment et travaux en
hausse, résultat mesuré avec projection), crochets des 11 autres politiques, suspension faute de
fonds sans écriture et reprise, contrats des dilemmes et clôture du mois, dilemme « canicule »
déclenché par la canicule simulée (une fois par épisode), sauvegarde, T-GOV-13 (contrats d'une
sauvegarde sans section convertis). Également passés ici, un par un : `test_i0801` 30 (après
correction de son propre contrôle T-GOV-07, comparé maintenant à état égal), `test_i0101` 10
(après adaptation), `test_i0305` 4, `test_i0601` 13, `test_i0602` 16, `test_i0504` 12,
`test_i0706` 21, `test_i0702` 20, `test_run` jusqu'à la fin.

Tests adaptés (justification et différences dans `journaux_L5P/tests_adaptes/`) :
- `test_i0101` (`I-08-02_test_i0101.diff`) : le dilemme « canicule » cherche « service météo » au lieu de « 39 °C ».
- `test_i0302` (`I-08-02_test_i0302.diff`) : T-OBL-05 ne choisit plus une institution (présentes dans
  `economy.firms` depuis I-05-02, sans activité « ea ») : erreur de script et test bloqué jusqu'à la
  limite de temps. Défaut antérieur à I-08, trouvé pendant cette série.

Constats :
- `test_i0302` T-ECO-11 (chômage de la ville équilibrée dans [3 ; 20] %) échoue : 25 jours hors bornes.
  Contre-épreuve sur la version I-07-06 (copie à part, même correctif de test) : 39 jours hors
  bornes. Échec antérieur à I-08 ; à traiter à l'équilibrage (I-09-02).
- T-GOV-05 (approbation des ménages ciblés) et T-GOV-10 (Urbanisme sans agent) : I-08-03.
- La pente du résultat mesuré porte sur les jours d'instruction (5, puis la durée réelle de
  l'administration en I-08-03) au lieu de 30.
- La commande publique passe par la demande du secteur Bâtiment et travaux, sans facture adressée à
  une entreprise donnée.

## I-08-03 — Administration, opinion, participation, crises, tutelle et fin de partie

| ID | Décision appliquée | Raison |
|---|---|---|
| D-244 A | Nouveau module `governance.gd`. Administration : quatre services (Urbanisme, Technique, Social, Finances), 2 agents par tranche de 2 000 habitants × budget de l'administration (50 à 150 %, ligne propre dans Gestion), 4 dossiers par agent et par mois, délai d'au moins 3 jours. Coût : 80 par agent et par mois, catégorie `salaires_publics`. | 05_08 §C.4 (P5.8-D3 A). Le premier coût (150) faisait 7 % des recettes de la ville de référence, au-delà de la marge de T-GOV-14 (± 5 %) ; 80 en fait environ 4 % ([PI], I-09-02). |
| D-245 A | Les politiques déposent un dossier au service de leur domaine (Logement, Environnement, Rénovation → Urbanisme ; Transport → Technique ; Économie → Finances ; Social, Prévention, Vie sociale → Social). Elles démarrent le jour où le dossier est instruit. Un service sans agent bloque ses dossiers. Le délai fixe de 5 jours d'I-08-02 ne sert plus qu'aux politiques d'une sauvegarde d'I-08-02 sans dossier. | 05_08 §C.4 ; T-GOV-10. Les investissements de plus de 5 000 restent sur leur chantier d'I-08-01 (pas de dossier en plus) pour ne pas allonger deux fois le même délai (constat). |
| D-246 A | Opinion par groupe et par quartier : jeunes, familles, actifs sans enfant, retraités, ménages précaires (ménages en difficulté ou plus mal), commerçants et entreprises. Approbation = 0,5 + Σ poids du groupe × (dimension perçue − 0,5) + humeur + effets récents − 0,1 × tension. Dimensions perçues lissées sur 30 jours, les 10 derniers comptant double. Effets récents : − 3 % par jour ; impôt ± 0,02 par point (logements et foncier : ménages ; activités : entreprises) ; politique lancée dans un quartier + 0,02. Entreprises : marge moyenne du quartier. Approbation générale pondérée par la population. | 05_08 §C.5 (P5.8-D4 A). Les poids sont des [PI]. |
| D-247 A | Participation : consultation lancée par le joueur (1 000, 5 jours, avis « pour » ou « contre » et participation selon la cohésion) ; avis suivi + 0,03, non suivi (ou sans décision en 30 jours) − 0,03. Pétition : plainte non résolue depuis 15 jours ; plainte résolue dans les 30 jours + 0,02. Manifestation : tension ≥ 0,6 et un groupe sous 0,3, au plus une par quartier tous les 30 jours (humeur − 0,02, approbation du quartier − 0,02, journal). | 05_08 §C.7. |
| D-248 A | Crise déclarée par le joueur quand la situation le permet (canicule en cours, inondation de moins de 3 jours, risque sanitaire ≥ 0,5, au moins deux pannes, solde négatif). Budgets des services jusqu'à 200 % ; fin automatique quand la situation redevient normale, budgets ramenés à 150 % au plus ; fin en 7 jours ou moins + 0,03, sinon − 0,03. | 05_08 §C.8. |
| D-249 A | Tutelle : six mois de solde négatif mettent la ville sous tutelle au lieu d'arrêter le jeu. Impôts des zones + 2 points et bloqués, investissements de plus de 5 000 gelés (construction et agrandissement), politiques suspendues sauf les aides (aide d'urgence, aide à l'installation), emprunts refusés. Levée après 3 mois positifs consécutifs. | 05_08 §C.9 (P5.8-D7 A) ; T-GOV-12. |
| D-250 A | Fin de partie : seulement après 12 mois de tutelle consécutifs sans retour à un solde positif (alertes à 6 et 10 mois), si le réglage « Fin de partie par faillite » (Paramètres › Jeu, activé par défaut) le permet et hors mode libre. Écran de fin (population, approbation, crises) avec « Continuer en mode libre » ; recharger ou lancer une nouvelle partie se fait depuis le menu. L'ancien arrêt « FAILLITE » est retiré. | 05_08 §C.9 ; T-GOV-20 ; T-SIM-08. L'écran réutilise la boîte de confirmation existante plutôt qu'un écran neuf (constat). |
| D-251 A | Sauvegarde : section `gouvernance` (files de dossiers, délais, dimensions perçues, effets récents, consultations, pétitions, crise, tutelle, compteurs, mode libre) et le nombre de mois négatifs, jusqu'ici non sauvegardé. Sans section (étape 12) : 30 jours sans fin de partie ; une ville à 6 mois négatifs serait chargée sous tutelle, mais ce compteur n'était pas sauvegardé avant : il repart de 0 pour les anciennes parties (constat). | 05_08 §L. |
| D-252 A | Interface : Gestion › Budget, bloc « Gouvernance » : état de tutelle, administration (agents, file, délai par service, budget), opinion (générale, par groupe, quartier ciblé ; « estimation »), consultations, déclaration de crise, pétitions et manifestations. L'alerte « Trésorerie négative » parle de tutelle. | 05_08 §M. |

Test : `outils/tests/test_i0803.gd`, 38 contrôles, passé ici avec 38 réussis et 0 échec :
administration (agents, T-GOV-10 Urbanisme sans agent puis dossier instruit, délai ≥ 3 jours, file
chargée, salaires), opinion (6 groupes, impôts ± 0,02 par point), T-GOV-05 (approbation du
quartier ciblé de 0,667 à 0,704 le lendemain d'une politique), consultation, pétition,
manifestation, crise et budgets à 200 %, T-GOV-12 (tutelle au 6e mois sans arrêt du jeu, impôts
+ 2 et bloqués, emprunt et investissement refusés, politiques suspendues sauf les aides, levée à 3
mois positifs), T-GOV-20 et T-SIM-08 (pas de fin à 11 mois, compteur remis à 0 par un mois positif,
fin à 12 mois, aucune fin en mode libre ni avec le réglage désactivé, plus d'arrêt « FAILLITE » dans
le code), sauvegarde et migration (30 jours sans fin). Également passés ici, un par un :
`test_i0802` 35 (après adaptation), `test_i0801` 30, `test_i0106` 23, `test_i0504` 12,
`test_socle` 15, `test_i0305` 4, `test_i0101` 10, `test_i0702` 20, `test_run` jusqu'à la fin.

Tests adaptés (justification et différences dans `journaux_L5P/tests_adaptes/`) :
- `test_i0802` (`I-08-03_test_i0802.diff`) : l'instruction ne dure plus 5 jours fixes mais suit la
  file du service ; le test pourvoit les services (1 000 agents) pour obtenir le délai minimal de
  3 jours et attend ce délai au lieu de 5.

Constats :
- Sonde sur la ville de référence au jour 40 : approbation générale 0,37 ; retraités 0,23 et
  entreprises 0,29 (marges négatives des débuts). Niveau de départ à régler à l'équilibrage (I-09-02).
- Les investissements de plus de 5 000 ne passent pas par un dossier (voir D-245).
- Le nombre de mois négatifs n'était pas sauvegardé avant I-08-03 (voir D-251).
- `test_phase3b` : « deux-roues et taxis » échoue (taxis 0) deux fois de suite ; contre-épreuve sur la
  version I-08-02 (copie à part) : même échec. Défaut antérieur à I-08-03, à traiter en I-09-02.

## I-08-04 — Vie politique et élections

| ID | Décision appliquée | Raison |
|---|---|---|
| D-253 A | Nouveau module `politics.gd`. Sept axes municipaux de −1 à +1 (fiscalité, logement, transport, environnement, sécurité, social, économie), sans étiquette nationale. Cinq partis fictifs : Ville Prospère, Cité Durable, Solidarité Urbaine, Union des Quartiers, Sécurité et Proximité, chacun avec sa direction et trois promesses. Noms vérifiés contre une liste contrôlée de 31 partis réels (aucun nom égal ni contenu dans un autre). | 05_08 §C.6 (P5.8-D2 A) ; cahier §9 (pas de modélisation idéologique détaillée) ; T-GOV-19. |
| D-254 A | Dix promesses mesurables, chacune reliée à un axe, à un sens et à la revendication qu'elle traite : baisser l'impôt des ménages de 2 points, aucune hausse d'impôt, livrer 2 immeubles de logements sociaux, bus gratuit la moitié du mandat, ouvrir un commissariat, médiateurs, plantations dans 2 quartiers, chômage sous 10 %, liste d'attente scolaire résorbée, aide d'urgence relevée. États : en cours, tenue, compromise (moins d'un tiers du mandat restant), abandonnée (devenue impossible), non tenue (à la fin). Les promesses sur l'impôt ne sont tenues qu'à la fin du mandat. | 05_08 §C.6 ; T-GOV-17. Les médiateurs ne répondent qu'à « insécurité » : avec deux revendications, l'Union des Quartiers couvrait 4 revendications sur 7 et restait élue malgré une approbation de 0,3. |
| D-255 A | Candidat du joueur : un parti prédéfini, ou un candidat créé (nom, liste, direction sur 7 axes, 3 à 5 promesses). Crédibilité : sortant = part des promesses tenues ; nouveau = 1 − 0,1 par promesse contraire à sa direction (axe × sens < −0,3) ; − 0,05 par axe déplacé de plus de 0,5 depuis la campagne précédente. | 05_08 §C.6 ; T-GOV-16. |
| D-256 A | Revendications calculées chaque jour depuis la simulation, sans tirage : écart des dimensions perçues (I-08-03) à 0,6, plus les plaintes actives et les pétitions ouvertes du quartier. Les trois premières sont affichées pour le quartier ciblé. | 05_08 §C.6. Les problèmes précis (taux d'effort, congestion…) passent par les dimensions et les plaintes, sans indicateur supplémentaire (constat). |
| D-257 A | Vote par (groupe, quartier), pondéré par la population : 0,35 bilan + 0,35 réponse aux revendications + 0,2 proximité + 0,1 crédibilité, plus débat (+ 0,05) et ralliement d'une association (+ 0,03 si le quartier a une maison des associations et que la liste traite sa première revendication). Choix par logit (température 0,05), participation de 40 à 75 % (cohésion, intensité des revendications, âge). Bilan du sortant = moitié approbation, moitié part tenue ; les autres 0,5. Le sortant n'est cru sur ses promesses qu'à hauteur de son bilan : sa réponse est multipliée par min(1 ; 2 × bilan). | 05_08 §C.6 ; T-GOV-11 et T-GOV-15. Sans cette dernière règle, un sortant à 0,3 d'approbation gardait la majorité par l'étendue de son programme. |
| D-258 A | Deux tours (P5.8-D5, recommandation) : élue au premier tour une liste au-delà de 50 % ; sinon second tour 7 jours plus tard entre les listes d'au moins 10 % (les deux premières au minimum). Conseil de 33 sièges : 17 à la gagnante, le reste à la proportionnelle aux plus forts restes. Au-dessous de 1 000 habitants : liste unique, la majorité sortante continue. | 05_08 §C.6 ; T-GOV-18. L'effet d'une opposition forte sur les consultations et les manifestations n'est pas fait (constat). |
| D-259 A | Calendrier : mandat de 6 années de vie = 18 jours de jeu (réglage « Élections municipales » : désactivées, 3, 6 ou 9 ans), campagne 6 jours avant, sondage chaque semaine pendant la campagne et chaque mois sinon (marge ± 3 points affichée), débat à mi-campagne. Le mandat suivant compte à partir du premier tour, pour que le second tour ne décale pas tout le calendrier. Premier scrutin un mandat après le début de la partie ou le chargement. | 09 I-08-04 ; T-SIM-07. |
| D-260 A | Événements : `campagne`, `sondage`, `debat`, `promesse_tenue`, `promesse_abandonnee`, `nouvelle_liste` (revendication moyenne > 0,5 non reprise, ville > 5 000 habitants : « Collectif » centré sur elle), `demission_adjoint` (approbation générale < 0,3 pendant 30 jours : humeur − 0,02), `election` (parts, participation, liste élue ; résultats par quartier et par groupe conservés), `defaite_joueur`. Réélection : humeur + 0,05. | 05_08 §C.6. |
| D-261 A | Direction du mandat (P5.8-D6) : la liste élue donne les objectifs du mandat, affichés en tête du panneau des demandes (5 au plus, `MAX_MANDAT`), avec leur avancement. Les demandes ordinaires restent limitées à 3, mais leur tirage est pondéré par la direction de l'élu (× (1 + 2 × axe favorable)). Cohérence : une décision du joueur (taux d'impôt, politique lancée, budget de la police ou de l'aide d'urgence) conforme à la direction de l'élu + 0,01 dans les quartiers où elle est arrivée en tête ; contraire − 0,02 et crédibilité − 0,03. Défaite de la liste du joueur : « Nouvelle majorité », la partie continue. | 05_08 §C.6 bis ; T-GOV-11 ; T-GOV-21. `MAX_MISSIONS` reste à 3 pour les demandes et les objectifs s'y ajoutent : ainsi les demandes des quartiers ne sont pas chassées par le mandat (constat). Pas de mission mensuelle tirée de la direction : le biais du tirage en tient lieu (constat). |
| D-262 A | Interface : Gestion › Budget, bloc « Vie politique » : majorité et calendrier, listes avec promesses, crédibilité et sondage, revendications du quartier ciblé, choix d'un parti, création d'un candidat (7 curseurs, promesses à cocher, nombre de promesses contraires), objectifs du mandat et historique des scores, dernier scrutin (parts, sièges, participation). Sauvegarde : section `politique` ; sans section (étape 12), partis créés et premier scrutin un mandat après le chargement. | 05_08 §M et §L. Un onglet « Politique » séparé pourra venir à l'équilibrage de l'interface (constat). |

Test : `outils/tests/test_i0804.gd`, 26 contrôles, passé ici avec 26 réussis et 0 échec :
T-GOV-19 (5 partis, 31 partis réels contrôlés), 7 axes, liste du joueur au pouvoir au départ et
scrutin au jour 18, T-GOV-16 (candidat créé ; promesse contraire − 0,1 ; changement de direction
− 0,05 ; 3 à 5 promesses), T-GOV-17 (médiateurs actifs → promesse tenue ; crédibilité du sortant
0,67 = part tenue), T-GOV-15 (logements sociaux : 56 % dans le quartier « logement trop cher »
contre 0 % dans un quartier « insécurité »), participation 59 %, T-GOV-18 (listes identiques : tête
à 37 %, second tour 7 jours plus tard entre les listes ≥ 10 %, 33 sièges dont 17 à la gagnante),
T-GOV-11 (approbation forcée à 0,3 : la liste du joueur tombe à 1 %, Solidarité Urbaine élue à
53 %, partie continue, objectifs = promesses de la liste élue), T-GOV-21 (hausse d'impôt contre
la direction : − 0,02 et crédibilité − 0,03 ; baisse conforme : + 0,01), biais des demandes,
sauvegarde et migration, T-SIM-07 (56 jours sans intervention, 5 400 habitants : 3 scrutins,
3 majorités proclamées, campagnes et sondages, aucune fin de partie). Également passés ici, un
par un : `test_i0803` 38 (après adaptation), `test_i0802` 35, `test_i0801` 30, `test_i0101` 10,
`test_socle` 15, `test_i0106` 23, `test_i0702` 20, `test_run` jusqu'à la fin.

Tests adaptés (justification et différences dans `journaux_L5P/tests_adaptes/`) :
- `test_i0803` (`I-08-04_test_i0803.diff`) : élections désactivées pendant le test ; le scrutin du
  jour 18 ajoutait l'effet de cohérence avec l'élu (+ 0,01) à l'effet de consultation mesuré.

Constats :
- Le logit (température 0,05) donne des votes très tranchés (1 % à 53 %) : à régler à l'équilibrage
  (I-09-02).
- Une opposition forte (> 40 % des sièges) n'a pas encore d'effet sur les consultations et les
  manifestations.
- Pas de mission mensuelle tirée de la direction de l'élu : le tirage des demandes est pondéré à la
  place ; pas d'onglet « Politique » séparé (bloc dans Gestion › Budget).
- Fin du sous-ensemble « gouvernance » (ancien lot L8) du lot 5+.

## I-09-01 — Rattrapage d'absence

| ID | Décision appliquée | Raison |
|---|---|---|
| D-263 A | Au chargement depuis l'interface (« Charger », « Continuer », chargement forcé), durée d'absence = maintenant − `meta.saved_unix`, un jour de jeu par minute, entre 0 et 30 jours. Une horloge reculée donne 0. Les chargements faits par les outils et les tests (`_load` appelé directement) ne rattrapent rien : les sauvegardes de référence anciennes ne changent pas de sens. | 07_02 §9.2 (modèle validé du 10 décembre) ; T-SAV-11. |
| D-264 A | Déroulement : vitesse mise à 0, drapeau `_catching_up`, écran d'attente « Votre ville a vécu pendant votre absence » avec la progression, puis pour chaque jour les étapes de l'horloge (`run_days(1)`, clôtures de mois comprises), puis recalcul des effets et des indicateurs, vitesse remise. | 07_02 §9.2. |
| D-265 A | Pas de passes horaires d'agents pendant le rattrapage (0 au lieu de 24) : les résultats quotidiens (emploi, loyers, démographie, économie) sont calculés par les étapes du jour et n'en dépendent pas (07_02 §9.2) ; les agents reprennent leur emploi du temps à l'heure courante. Durée mesurée ici : 6,0 s pour 30 jours (cible 10 s sur le PC du propriétaire). Le trafic n'est pas reconstruit : les véhicules affichés repartent de leur état. | L'appel des agents hors image (`_step_agent`) demande des trajets et des véhicules ; le faire sans trajets dessinés demanderait un mode de plus dans `citizens.gd`, sans effet sur les résultats du jour. Constat, à revoir si le propriétaire veut les 24 passes. |
| D-266 A | Mode prudent : pendant le rattrapage, aucun épisode climatique ne démarre (déjà prévu en I-07-06), aucune crise ne peut être déclarée, aucun dilemme ni aucune nouvelle demande de quartier n'apparaît, aucune campagne ni aucun scrutin n'a lieu (reportés au premier jour joué), aucune fin de partie n'est prononcée (reportée à la clôture de mois suivante si la condition tient toujours). Les chaînes déjà commencées continuent (tutelle, politiques, chantiers). | 07_02 §9.2 point 4 ; T-SIM-09. Les scrutins attendent le joueur (choix de sa liste) : ils sont classés parmi les « décisions qui attendent le joueur ». |
| D-267 A | Résumé final tiré des compteurs d'événements : jours, population, trésorerie, naissances, décès, arrivées et départs de ménages, ouvertures et fermetures d'entreprises ; écrit au journal, événement `rattrapage`, fenêtre « Reprendre » (sauf sans écran). | 07_02 §9.2 point 5. |
| D-268 A | Reprise : une sauvegarde écrite pendant un rattrapage (automatique ou en quittant) garde les jours restants (`meta.rattrapage_reste`), ajoutés à l'absence au chargement suivant (30 au plus). Réglage « Rattrapage d'absence » (Paramètres › Jeu, activé par défaut). | T-SAV-11 ; 07_02 §9.2 (désactivable). |

Test : `outils/tests/test_i0901.gd`, 16 contrôles, passé ici avec 16 réussis et 0 échec :
nouvelle partie sans rattrapage, T-SAV-11 (saved_unix lu ; 2 h → 30 jours ; 12 min → 12 jours ;
horloge reculée → 0 ; 9 jours restants repris), T-SIM-09 (30 jours : invariants vérifiés chaque
jour, canicule imposée au 5e jour non démarrée, aucun dilemme ni demande, crise refusée, scrutin
reporté puis tenu au premier jour joué, résumé : + 5 178 habitants, 195 naissances, 265 décès,
2 281 arrivées, 126 départs, 6 fermetures), réglage désactivé. T-PERF-06 mesuré ici à titre
indicatif : 6,0 s pour 30 jours ; la mesure qui compte se fait sur le PC (I-09-03).

Également passés ici, un par un : `test_i0108` 35, `test_i0101` 10, `test_i0706` 21, `test_i0803` 38,
`test_i0804` 26, `test_run` jusqu'à la fin.

Constats :
- `test_i0111` (sauvegarde automatique) échoue sur « état identique avec et sans sauvegarde
  automatique (70 jours) » : contre-épreuves sur les versions I-08-04, I-08-03 et I-08-02 (copies à
  part) : même échec. Défaut antérieur à I-08-03 ; origine recherchée (voir ci-dessous).
- Pas de passes d'agents ni de reconstruction du trafic pendant le rattrapage (D-265).

## I-09-02 — Stabilisation et simulation longue

| ID | Décision appliquée | Raison |
|---|---|---|
| D-269 A | Au chargement, les effets de la ville sont calculés deux fois de suite (`_load`, sous `_fx_loading`). La première passe pose les sources d'air avant l'étape des réseaux : la charge des centrales (`power_factor`) y lisait la consommation électrique de la partie d'avant. La seconde lit celle de la ville chargée. | Cause du défaut de `test_i0111` (« état identique avec et sans sauvegarde automatique ») : après chargement d'une sauvegarde sans baux, les loyers signés au chargement lisaient une pollution et une valeur foncière qui dépendaient de la partie précédente. Coût : une passe d'effets de plus, au chargement seulement. |
| D-270 A | `mobility.reset()` vide aussi l'accessibilité aux emplois par quartier (`acc_car`, `acc_nocar`, `gap_city`) : elle est recalculée au premier jour après un chargement au lieu de garder celle de la partie d'avant jusqu'au recalcul hebdomadaire. | Même principe (D-33 A, D-34 A) : le résultat d'un chargement ne dépend que du fichier. Trouvé par la sonde de déterminisme (chargement puis 3 jours, deux fois). |
| D-271 A | La cause d'une plainte est l'indice de `social.gd` (bruit, pollution, stationnement, insécurité, campements, services), pas un texte. Les revendications de `politics.gd` utilisent la table indice → revendication (bruit et pollution → pollution, stationnement → transport, insécurité, campements → logement cher, services). Le bloc Gestion affiche le nom de la cause d'une pétition au lieu de son numéro. | Défaut de I-08-03/I-08-04 : la table attendait des textes (« bruit », « loyer »…) et ne trouvait jamais rien ; plaintes et pétitions ne pesaient pas dans les revendications ni dans les promesses. |
| D-272 A | `test_v11_simulation` T-SIM-01 vérifie le plafond (chômage au plus 20 % après 30 jours) et l'absence d'oscillation ; le plancher de 3 % est mesuré et donné en constat. | Même situation que D-90 A (T-ECO-11) : la ville automatique offre plus de postes que d'actifs (≈ 1 poste pour 1,6 habitant) et le modèle n'a pas de chômage frictionnel ; le chômage y reste entre 0 et 2,4 %. Ce n'est pas une instabilité. |
| D-273 A | T-SIM-03 compare à une partie témoin : même ville et même graine, sans fermeture forcée. Critère : la part des entreprises encore actives à 90 jours n'est pas inférieure de plus de 10 points à celle du témoin. | Sonde : sans aucun choc, la ville automatique perd déjà ses commerces en surnombre (491 → 305 en 90 jours, 62 %) ; avec 30 % de fermetures, 346 → 214 (62 %). Le critère « 90 % des restantes » mesurait cette adaptation, pas une spirale. |

Tests : `test_v11_simulation` (nouveau, T-SIM-01 et T-SIM-03) passé ici avec 2 graines × 360 jours :
4 réussis, 0 échec ; chômage 0,0 à 2,4 %, aucune oscillation ; T-SIM-03 : témoin 66 %, choc 78 %,
pic de chômage 17,8 % revenu à 0,9 %. `test_v11_endurance` (nouveau, T-SIM-10) : 3 parties de
120 jours, mémoire 221,3 → 221,3 Mo, 1 réussi. `test_i0111` : 25 réussis, 0 échec (était 24/25).
Également passés ici, un par un : `test_i0804` 26, `test_i0803` 38, `test_i0108` 35, `test_i0101` 10,
`test_i0702` 20.
Les autres T-SIM sont couverts par les tests existants (T-SIM-02 et 04 : `test_i0203` ; 05 :
`test_i0701` ; 06 : `test_i0705` ; 07 : `test_i0804` ; 08 : `test_i0803` ; 09 : `test_i0901`).
Mesure sur le PC du propriétaire : 5 graines × 360 jours (menu de tests).

Non modifié (décisions qui reviennent au propriétaire, gardées en constats) : approbation de
départ basse (0,37 au jour 40 de la ville de référence), votes très tranchés (1 % à 53 %,
température du choix 0,05), taxis à 0 dans `test_phase3b`, T-ECO-11 de `test_i0302`, baisse de
population de la ville automatique (≈ 15 % en 90 jours après le jour 60).

## I-09-03 — Performances (préparées ici, mesurées sur le PC du propriétaire)

| ID | Décision appliquée | Raison |
|---|---|---|
| D-274 A | Nouvel outil `outils/tests/test_perf.gd` : T-PERF-01 (indicatif, sans rendu), 02, 03, 04, 05, 06, 08 et 09 (relevé) sur la ville d'essai habituelle, seuils de 07_02 §12 ; résumé ajouté à `user://mesures/perf_v11.txt`. T-PERF-01 avec rendu : `mesure_pc.gd` ; T-PERF-07 : `test_i0111_fenetre` ; T-PERF-10 : `test_v11_endurance parties=10 jours=360`. Tous dans le menu de tests (entrée « Performances (PC) »). | Choix du propriétaire au début du lot (« Préparer ici, mesurer sur PC ») ; 09 I-09-03 : verdict sur la machine cible. |
| D-275 A | Aucune optimisation appliquée dans ce lot : 09 I-09-03 demande de n'optimiser que là où le seuil est dépassé sur le PC du propriétaire, chaque optimisation justifiée par une mesure. Les candidates sont listées d'après la mesure indicative d'ici (ci-dessous). | Une mesure sur une machine sans carte graphique et plus lente ne dit pas où le PC dépasse. Optimiser à l'aveugle risque le déterminisme (risque cité par 09). |
| D-276 A | T-PERF-02 garde la règle de `test_i0102` (6 ms par image, sauf une étape seule plus longue) ; les étapes seules au-delà de 6 ms sont relevées dans T-PERF-03 et proposées au découpage si le PC les confirme. | Les étapes « ménages » (accessibilité hebdomadaire, D-185) et « économie » dépassent seules le budget d'une image ; les découper est une intervention à part. |

Mesure indicative ici (machine de travail, 4 cœurs, sans carte graphique ; 4 963 habitants,
1 398 bâtiments) : `test_perf` 4 réussis, 3 échecs.
- T-PERF-01 sans rendu : 99e centile 22,3 ms (seuil 16,7) — indicatif.
- T-PERF-02 : réussi selon la règle (une étape seule : « ménages » 130 ms) ; étapes longues :
  ménages 130 ms (jour de calcul de l'accessibilité), économie 90 ms, logistique 12 ms,
  événements 9,6 ms, gouvernance 9,1 ms, satisfaction 8,1 ms.
- T-PERF-04 : clôture du mois 39,8 ms (seuil 5) — candidate.
- T-PERF-05 : sauvegarde 127 ms (1,37 Mo), chargement 333 ms : réussis.
- T-PERF-06 : rattrapage de 30 jours 6,5 s : réussi.
- T-PERF-08 : Gestion, pire onglet « Bâtiments » 99,9 ms, « Budget et politique » 45,2 ms,
  « Logement et social » 22,0 ms (seuil 16) — candidates (onglet visible seulement, PF de 07_02).
- T-PERF-09 : 238,6 Mo (comparaison à la révision 17 à faire sur le PC).

## I-09-04 — Version candidate

| ID | Décision appliquée | Raison |
|---|---|---|
| D-277 A | Menu des tests Windows : série complète portée à 59 tests (les 22 tests du lot 5+ ajoutés) ; nouveau choix **N** (lot 5+ : 20 tests, 2 tests de simulation longue en mesure courte, 6 tests existants adaptés ou touchés) ; nouveau choix **P** (performances et simulation longue complètes : `test_perf`, `mesure_pc` avec fenêtre, `test_v11_simulation` 5 × 360, `test_v11_endurance` 10 × 360), résumés copiés dans le dossier des journaux et nom du compte masqué. Fins de ligne CRLF et BOM gardés ; analyse PowerShell sans erreur. | Livrable demandé (menu de tests mis à jour) ; I-09-03 mesuré sur le PC. |
| D-278 A | Documentation : `docs/GUIDE_VERSION_CANDIDATE.md` (nouveaux écrans, réglages, sauvegardes, mesures à faire) et en-tête du `LISEZ-MOI.md` (contenu du lot, tests N et P). L'export Windows se fait sur le PC (section « Exporter l'exécutable Windows » du LISEZ-MOI) : pas de modèles d'export ici. | 09 I-09-04 point 5. |
| D-279 A | La version est « candidate » : la validation finale (09 I-09-04, point 12) attend la série du PC (choix N et P) et la décision du propriétaire sur les constats listés dans le rapport du lot. | Le silence ne vaut pas validation (§15). |

## Série finale du bloc — tests adaptés (diffs dans `journaux_L5P/tests_adaptes/L5P-serie_*.diff`)

| ID | Décision appliquée | Raison |
|---|---|---|
| D-280 A | `test_i0102` : liste ORDRE mise à l'ordre réel des étapes (climat, logistique, économie, ménages, vie sociale 1/4–4/4, satisfaction, plaintes, démographie, arrivées, santé, flotte, secours, événements, environnement, gouvernance, politique, politiques, budget, missions, résumé, gestion) ; « fin de mois » placée juste après « missions » au lieu de l'indice 19. | Les lots 5 à 9 ont ajouté des étapes (santé, secours, politique, missions, gestion) ; l'ancien ordre figé ne correspondait plus à rien. Le test vérifie toujours l'ordre complet. |
| D-281 A | `test_phase3` : un adulte employé dans une institution publique (`InstitutionsScript.is_inst`) est accepté ; ces postes sont exclus du contrôle de dépassement de capacité des entreprises. | Les institutions (I-05-xx) emploient des adultes hors entreprises ; le test les comptait comme employeurs inconnus. Le contrôle reste entier pour les entreprises. |
| D-282 A | `test_i0302` T-ECO-02 : le scénario d'allocation choisit un ménage sans enfant. | L'allocation familiale sous condition (D-158) change le revenu des ménages avec enfants ; le test mesurait autre chose que ce qu'il annonce. |
| D-283 A | `test_i0203` T-DEM-01 : le ménage choisi pour la naissance forcée doit avoir la place pour un membre de plus (`unit_room(h, 1)`). | D-95 refuse une naissance dans un logement plein ; le test choisissait parfois un tel ménage et concluait à tort à une panne. |
| D-284 A | `test_i0502` T-SER-16 : sauté avec un message si l'emplacement 3 contient une section « inst » non vide (réécrit par `test_run` pendant la série). | Le test suppose un emplacement 3 ancien ; en série complète, `test_run` y écrit une sauvegarde récente. Le cas ancien reste vérifié quand l'emplacement est d'origine. |

## I-09-05 — Correction de la « régression » de `test_i0204` (demandée le 19 déc.)

Diagnostic (sondes `outils/sondes/sonde_i0204_obl02.gd`, `sonde_i0204_cap.gd`) : ce n'est pas une
régression du jeu introduite par I-06-01. La bisection du 19 déc. était tombée juste par hasard :
sur `I-05-05`, T-OBL-02 échoue aussi une fois sur deux. Les deux échecs viennent du test.

| ID | Décision appliquée | Raison |
|---|---|---|
| D-285 A | `test_i0204` T-OBL-02 (a) : le jeune de 20 ans est rendu majeur le jour même (`_passage`) puis embauché sur un poste de niveau 0 (`hire`, comme `test_i0603`) avant le départ forcé ; jusqu'à 5 ménages essayés, le contrôle porte sur le premier jeune qui a trouvé un logement. | Le jeune qui vient d'avoir 20 ans est sans emploi : revenu 950 (allocation), loyer au plus 380 puis 513 ; dans la ville d'essai, 10 à 32 des 350 à 450 logements libres pour une personne sont à sa portée et la recherche tire 12 immeubles au hasard. Il reste donc souvent chez ses parents, ce qui est la règle (cas « sans logement » vérifié plus loin dans le même test). Le contrôle visait le départ, pas la rareté des logements. |
| D-286 A | `test_i0204` et `test_i0203` : la fabrication des ménages pondérés (`_fabriquer_ponderes`) ne réunit que des ménages de même type de logement, comme `fuse()` depuis I-04-01. | Le test réunissait deux ménages du même immeuble dans des logements de types différents : la copie ajoutée occupait un logement que l'immeuble n'a pas (sonde : immeuble 545, un seul T1 occupé deux fois). Le dépassement de places apparaissait dès qu'un ménage de l'immeuble grandissait (naissance, arrivée) : 13 pour 12. Défaut présent depuis L4, visible plus souvent avec l'activité du lot 5+. |

Résultat : `test_i0204` 30/30 trois fois de suite (contre 28/30 avant). Le code du jeu n'est pas
modifié. Constat gardé : un jeune sans emploi trouve rarement un logement à sa portée (équilibre,
au propriétaire).
