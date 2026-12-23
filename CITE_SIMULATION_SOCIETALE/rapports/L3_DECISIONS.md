# Lot L3 — Décisions prises pendant le bloc

Le propriétaire a demandé le lot L3 en un seul bloc (15 déc. 2026), avec cette règle : pour chaque
décision, la recommandation est appliquée, numérotée à partir de D-56, avec sa raison. Toutes sont
reprises dans le rapport de lot. **Aucun test n'a été lancé pendant le bloc** : la série complète
est faite à la fin du lot.

## I-03-01 — Entreprises et postes par niveau

| ID | Décision appliquée | Raison |
|---|---|---|
| D-56 A | L'entreprise est un enregistrement `economy.firms[fid]` (local, secteur, ouverture, postes, salaires, titulaires). Son type, son activité et sa trésorerie restent rangés sous les clés courtes `et`, `ea`, `ec` du local occupé ; elles n'existent que si une entreprise occupe le local. | La fiche, Gestion, la sauvegarde et 6 tests lisent ces clés. Les déplacer ne change rien au modèle et casserait beaucoup de code pour rien. |
| D-57 A | Qualification à l'arrivée pour les profils que `05_02` §C.2 ne donne pas : étudiant 20 / 60 / 20 %, retraité 15 / 60 / 25 %, monoparental comme modeste. À 18 ans : niveau 2 avec 5 % + 35 % × couverture scolaire du quartier, niveau 1 avec 35 % + 25 % × couverture. | `05_02` ne fixe que modeste, intermédiaire et aisé ; la couverture scolaire existe déjà (`_cov`). |
| D-58 A | Chaque titulaire produit `PROD × NIV[niveau] × génération × (1 + CHARGES)`. | Les salaires dépendent maintenant du niveau et portent 45 % de charges : sans ce facteur, toutes les entreprises passeraient en perte et la marge de la phase 2 (≈ 10 %) serait perdue. |
| D-59 A | Une entreprise sans aucun titulaire ne change pas son activité (marge non mesurable) ; sa trésorerie paie le loyer des locaux. | Sinon une entreprise neuve, encore vide, réduirait ses postes avant d'avoir pu embaucher. |
| D-60 A | Pour un agent, `_work` reste l'identifiant du local (trajets, stationnement, sauvegarde) ; le poste est porté par `_firm` (fid) et `_plevel`. | Un local n'a qu'une entreprise à la fois : le local se déduit du fid. Le trafic et les tests lisent des identifiants de bâtiments. |
| D-61 A | Postes ouverts = capacité × activité, réduits par le site seulement en cas d'incendie, de chantier, ou de coupure d'électricité ou d'eau de plus de 2 jours. | Règle de `05_02` §C.4 (« plus de 2 jours ») : une coupure brève ne licencie personne. |
| D-62 A | La fusion des ménages pondérés exige aussi le même poste (entreprise, niveau) et la même qualification. | Sinon des titulaires changeraient d'entreprise en fusionnant (INV-03 faux). |
| D-63 A | Migration, étape 6 : une personne sans agent occupée reprend un poste dans la première entreprise qui a de la place, en tournant ; niveau le plus bas qui a assez de postes ; qualification relevée au niveau du poste si besoin ; sans place : chômeuse, comptée au rapport. | Règle de `05_02` §L ; les personnes sans agent n'avaient pas d'employeur précis avant. |

## I-03-02 — Recrutement et licenciement

| ID | Décision appliquée | Raison |
|---|---|---|
| D-64 A | Quand l'activité baisse, les postes en trop ferment au rythme des licenciements : postes ouverts = max(postes voulus, titulaires restants). | Avec le plafond de 20 % de licenciements par jour (§K), fermer tous les postes d'un coup rendrait INV-03 faux plusieurs jours. |
| D-65 A | Le plafond de 20 % des titulaires par jour (§K) s'applique aussi au scénario T-OBL-05 ; le test suit les licenciements sur plusieurs jours. | `08` T-OBL-05 attend 5 licenciements sur 10 le même jour, ce qui contredit le garde-fou §K de `05_02`. Le garde-fou contre les spirales l'emporte. |
| D-66 A | Une personne sans emploi depuis aujourd'hui (licenciée, arrivée) ne peut être embauchée qu'à partir du lendemain. | `05_02` §K : « recherche d'emploi les jours suivants » ; le revenu du jour reflète la perte d'emploi (T-ECO-02). |
| D-67 A | L'événement `offres` n'est pas publié. | Aucun système ne le lit encore ; un enregistrement par entreprise et par jour chasserait du bus les causes utiles (4 096 récents). Les postes libres se lisent dans `economy.firms`. |
| D-68 A | La démission (trajet > 60 min) n'est examinée qu'au déménagement du ménage. | C'est la règle de §C.4 ; un contrôle quotidien démissionnerait en masse les jours d'embouteillage. |
| D-69 A | Ordre des entreprises qui recrutent : tiré chaque jour (générateur « economie ») ; niveaux élevés d'abord. | Sans tirage, les premières entreprises du registre prendraient toujours les meilleurs candidats. |

## I-03-03 — Fermeture différée et reprise des locaux

| ID | Décision appliquée | Raison |
|---|---|---|
| D-70 A | Fermeture après **2 jours consécutifs** sous le seuil (`05_02` §C.1) ; le jour J de T-OBL-06 est le second. | `08` T-OBL-06 force la trésorerie puis lance un jour ; `05_02` §C.1 demande 2 jours. La règle de conception l'emporte ; le test force 2 jours. |
| D-71 A | Indice de demande d'un secteur = 1 + demande de la zone (`_demand`, de −1 à 1), soit 0 à 2, au niveau de la ville. | Les indices par quartier (§C.7) demandent la captation des dépenses (I-03-04) ; la demande de zone existe déjà et suit les mêmes ratios (habitants, diplômés, marchandises). |
| D-72 A | `bankrupt(id)` reste un nom accepté : il ferme l'entreprise du local (plus de repreneur). | Utilisé par l'outil de forçage et deux tests. |
| D-73 A | Sauvegardés avec le local : jour de fermeture (`fc`), jours de coupure (`eo`) et jours sous le seuil (`ff`) ; au chargement, un local sans entreprise suit la règle des bâtiments neufs. | Sinon une partie rechargée ne suivrait pas le même cours qu'une partie non interrompue (T-INT-06, T-INT-09). |
| D-74 A | Gestion : « Faillites ce mois » devient « Fermetures ce mois » (anciens et nouveaux événements comptés) ; texte d'aide mis à jour. | Le bâtiment n'est plus dégradé et il n'y a plus de repreneur : l'ancien texte était faux. |
| D-75 A | Un local d'entreprise vacant suit la règle d'abandon existante (vacant plus de 6 jours et hp < 30) ; un local abandonné ne reprend pas. | Étape 17 de `06` §5 ; l'usure propre à la vacance viendra avec I-04-04. |

**Tests existants adaptés (T-ECO-16, prévu par la feuille de route pour I-03-03)** : ils vérifiaient le repreneur immédiat de la révision 17, que I-03-03 remplace. Différence complète : `journaux_L3/tests_adaptes/I-03-03_tests_existants.diff`.
- `test_phase2` : « chaque bâtiment d'emploi a son entreprise » compte aussi les locaux vacants ; le contrôle de faillite force 2 jours, attend `entreprise_fermee` et un local vacant.
- `test_socle` : le forçage de faillite attend un local vacant, sans entreprise, au lieu d'une activité de 0,6.
- `test_i0109` : après `bankrupt`, le local est « vacant » au lieu d'« occupé » ; toujours ni abîmé ni abandonné.

## I-03-04 — Budget des ménages, consommation, stocks

| ID | Décision appliquée | Raison |
|---|---|---|
| D-76 A | Le budget avance d'un jour à la fois (1/longueur du mois) juste après le calcul des revenus ; mois de loyer dus = partie entière de dette ÷ loyer ; `budget_menace` est publié le jour où ce nombre atteint 2. | Même cadence que les autres flux (I-01-03) ; un seul événement par passage du seuil. |
| D-77 A | Poids d'un commerce dans la captation = titulaires réels × facteur du site ÷ (1 + distance en quartiers). | `05_02` §F.3 dit « capacité × activité » ; depuis I-03-01 l'effectif réel suit déjà l'activité, et un commerce vide ne vend rien. |
| D-78 A | Une personne sans agent (ménage pondéré) dépense 100 € de transport par mois si elle se déplace. | Son mode habituel n'est pas suivi ; 100 € est le milieu des trois montants de §C.5. |
| D-79 A | Ancienne sauvegarde sans budget : épargne = un mois de revenu, aucune dette. | Étape de migration de `05_02` §L ; sans réserve, les ménages modestes seraient menacés dès le premier mois. |
| D-80 A | Les aides restent payées hors du budget municipal dans ce lot ; leur total mensuel est mesuré (`aids_m`). | La part municipale relève de 5.4 (P5.4-D1) ; les passer au grand livre changerait l'équilibre de la caisse avant L5. |
| D-81 A | Un ménage qui arrive apporte une épargne d'un mois de revenu estimé. | Même raison que D-79 A. |
| D-82 A | Les achats des commerces ne sont pas ajoutés à leurs charges ; avant la première journée de dépenses connue, un commerce garde la règle de recettes d'avant ; la clientèle affichée et son effet sur la satisfaction ne changent pas. | `PROD` est calibré marges comprises (sonde de 40 jours : 8 fermetures sur 518 entreprises) ; ajouter les achats sans recalibrage ferait fermer les commerces. |
| D-83 A | Les commerces « Alimentation » captent l'alimentation ; les quatre autres types captent les loisirs et biens. | Destinataires du tableau de §C.5. |

Sonde de calibrage (pas un test ; `outils/sondes/sonde_i0304.gd`, 40 jours, ville de 4 000 habitants au départ) : recettes des commerces = 97,5 % des dépenses d'alimentation et de loisirs (le reste n'a pas de commerce voisin) ; 8 fermetures sur 518 entreprises ; indices de prix entre 0,80 et 1,16 ; stocks positifs ; aucun ménage menacé ; INV-09 juste chaque jour.

## I-03-05 — Impôt des entreprises sur le chiffre d'affaires

| ID | Décision appliquée | Raison |
|---|---|---|
| D-84 A | Impôt = taux ÷ 100 × chiffre d'affaires × 0,35 × **0,002** (coefficient de calibrage `TAX_CAL`). | La formule de §C.9 seule multiplierait la recette des entreprises par environ 600 (sonde : 600 000 € contre 1 000 € par mois) et contredirait T-ECO-12 (± 30 %). Le coefficient garde l'assiette et la proportion au taux voté, avec une recette du même ordre qu'avant. **Confirmé par le propriétaire le 16 déc. (« ● »)** ; le niveau de l'impôt des entreprises est un choix d'équilibre (lot L8, gouvernance). |
| D-85 A | La recette reste inscrite chaque jour au grand livre (1/longueur du mois, catégorie `impots_entreprises`), et non en une fois à la clôture. | Même mouvement de caisse que tous les autres flux depuis I-01-06 ; le total du mois est le même. |
| D-86 A | Un local vacant (sans entreprise) ne paie pas d'impôt des entreprises. | Sans chiffre d'affaires, l'assiette est nulle ; l'ancienne formule taxait la surface même vide. |

## Corrections de fin de lot (après la première série)

| ID | Décision appliquée | Raison |
|---|---|---|
| D-87 A | Une sauvegarde écrite avant I-03-04 (sans section « economy ») : ses locaux d'emploi qui n'ont ni entreprise, ni type, ni jour de fermeture ouvrent leur entreprise au premier jour, comme avant L3, sans condition de demande. | Régression trouvée par `test_i0109` : les sauvegardes du format 10 n'ont pas d'entreprises enregistrées ; avec la règle des bâtiments neufs (D-73 A), toute une ville chargée pouvait rester sans entreprise. |
| D-88 A | Les décisions de l'économie (choix du candidat, trajet ≤ 60 min, démission) utilisent la durée de trajet estimée (distance à vol d'oiseau × 1,25), jamais le champ exact des itinéraires. | Le champ exact dépend du cache et du budget de calcul de l'image : deux parties identiques prenaient des décisions d'embauche différentes. |
| D-89 A | Dans `test_i0303` et `test_i0304`, la comparaison de deux chargements dans le même processus devient une mesure ; le critère de déterminisme reste T-INT-09 (deux processus). | Sonde `journaux_L3/diagnostic/` : dans un même processus, avec l'arbre actif, la suite s'écarte dès le premier jour, **déjà avant L3** (constat d'I-02-04b ; l'arbre en pause reste vérifié par `test_i0204b`) (durées de trajet et cache d'itinéraires gardés d'une partie à l'autre, qui pèsent sur la satisfaction et les arrivées). Écart à traiter avec la mobilité (L6) ou par une intervention dédiée : **point signalé au propriétaire**. |
| D-90 A | T-ECO-11 est jugé sur une ville équilibrée (même construction, locaux d'emploi démolis au hasard jusqu'à 1,1 poste ouvert par actif) ; la ville d'essai, qui a deux postes par actif, reste une mesure. | Dans la ville d'essai, le chômage ne peut être que frictionnel (1 % environ) : le critère [3 ; 20] % suppose une ville où les postes ne dépassent pas de loin les actifs. Ville équilibrée : 7,0 % au jour 20, 14,7 % au jour 60, 7,5 % au jour 120, variation au plus 4,5 points sur 10 jours. **Confirmé par le propriétaire le 16 déc. (« ● »).** |
| D-91 A | Dans `test_i0302`, la stabilité de T-ECO-11 se mesure par les allers-retours (un pic ou un creux puis retour) sur 10 jours, et non par l'écart maximum − minimum ; l'écart brut reste affiché comme mesure. T-ECO-02 a son propre scénario : un ménage d'un seul actif, de poids 1, dont l'actif est licencié, revenu recalculé le jour même. | Série finale : la ville équilibrée a un chômage qui monte lentement de 7 à 15 % puis redescend ; l'écart max − min sur 10 jours (5,2 points) compte cette tendance comme une oscillation. Pour T-ECO-02, aucun licencié du scénario général n'était seul actif de son ménage (0 cas). Appliquée après la série finale : `test_i0302` 13/13, écart brut le plus grand 5,6 points, mesuré. **Confirmé par le propriétaire le 16 déc. (« ● »).** |

**Tests du lot corrigés après la première série** (tests nouveaux du lot, pas des tests existants) : `test_i0302` (état initial de T-OBL-04 et T-OBL-05 conforme à 08 ; niveau des licenciés relevé avant la journée ; revenu de la veille pour T-ECO-02 ; D-90 A), `test_i0303` (fermetures comptées pour l'entreprise étudiée seulement ; usure normale tolérée ; abonnement unique au bus ; chômage du logement comparé au recalcul ; D-89 A), `test_i0304` (captation et recettes comparées sur les mêmes dépenses ; T-ECO-03 et T-ECO-04 mesurés le jour même ; D-89 A), `test_i0305` (aides mesurées le jour même).

## Validation du lot (16 déc., « ● ») : tests existants adaptés

Le propriétaire a validé le lot avec mes recommandations et demandé de ne pas relancer les tests ici : il les fait sur son PC. Différentiel : `journaux_L3/tests_adaptes/validation_L3_tests_existants.diff`. Syntaxe contrôlée ; **non exécutés ici**.

| Test | Adaptation appliquée | Raison |
|---|---|---|
| `test_i0105` | Le jour rejoué compte les seuls nouveaux événements d'essai. | Le recrutement rejoué publie des `embauche` sans abonné dans ce test ; la propriété vérifiée ne change pas. |
| `test_i0201` | T-DEM-12 : emplois = emplois du fichier − personnes sans poste libre annoncées par la migration (étape 6). | D-63 A : la migration ne donne pas plus de postes qu'une entreprise n'en a. |
| `test_i0205` | T-OBL-03 : les chômeurs forcés sont écartés du recrutement par le test (date de chômage mise au jour même avant l'étape 20, rétablie avant l'étape 40). | Les postes sont recalculés chaque jour : on ne peut pas les « fermer » durablement. Le jeu n'est pas modifié. |
| `test_i0203`, `test_i0204` | **Option A, choisie par le propriétaire le 16 déc.** : après la fusion, le test fabrique 15 ménages pondérés comme la fusion du jeu (même immeuble, même profil, même composition par âge et statut, aucun titulaire de poste ; 3 copies au plus), sans changer la population ; vérifications inchangées. Différentiel : `option_A_test_i0203_i0204.diff`. | La première recommandation (plafond d'agents plus bas) ne marchait pas : 5, 5 et 2 ménages pondérés aux plafonds 500, 200 et 100 (`sonde_ponderes.log`). Option A contrôlée par la sonde (pas un test) : 15 fabriqués, 19 pondérés en tout (13 à 21 en L2), population 4 030 → 4 030, INV-01 juste (`sonde_ponderes_option_A.log`). Tests non exécutés ici. |

Menu des tests (`outils/menu_tests.ps1`) : les 5 tests du lot ajoutés à la série complète (33 tests) ; nouveau choix « L » : 12 tests (lot L3 et tests adaptés ou touchés, `test_audit` compris). Syntaxe PowerShell contrôlée, 0 erreur.

