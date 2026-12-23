# Lot L3 — Économie et emploi : rapport de lot

Rédigé le 16 décembre 2026. Lot fait en un bloc à la demande du propriétaire (15 déc. : « fait le lot 3 en un blok puis fait les testes adéquats une fois le lot finit »). Règles du bloc, choisies par le propriétaire : décisions prises selon ma recommandation et notées D-56 et suivantes ; tests existants adaptés seulement là où la feuille de route le prévoit ; une seule série complète, à la fin. **Validé le 16 déc. 2026 par le propriétaire avec mes recommandations (« ● »)** ; tests finaux à faire sur son PC (§7).

Toutes les décisions, avec leur raison : `rapports/L3_DECISIONS.md` (D-56 A à D-91 A).

## 1. Ce que le lot devait faire

D'après la feuille de route (09, §6), le lot L3 remplace l'emploi « global » de la révision 17 par de vraies entreprises :
- chaque local d'emploi a son entreprise, avec des postes par niveau de qualification et des salaires ;
- les entreprises embauchent des chômeurs qualifiés et proches, et licencient quand leur activité baisse ;
- une entreprise qui ferme libère son local, qui reste vacant jusqu'à une reprise ;
- les ménages ont un budget complet (épargne, dette, impayés), leurs dépenses font les recettes des commerces ;
- l'impôt des entreprises est assis sur leur chiffre d'affaires.

## 2. Les interventions

Chacune a son point de restauration `avant-…` et son étiquette git.

1. **I-03-01 — Entreprises et postes** (D-56 A à D-63 A ; commit adc1621).
   - Registre des entreprises (`fid`), une par local ; postes ouverts et tenus à 3 niveaux ; salaire selon le niveau et la génération.
   - Chaque personne occupée tient un poste précis ; qualification tirée à l'arrivée ou à 18 ans selon l'école.
   - Migration des sauvegardes (étape 6) : entreprises identifiées, emplois repris sans dépasser les postes.
2. **I-03-02 — Recrutement et licenciement** (D-64 A à D-69 A ; commit 5d0270a).
   - Recrutement chaque jour : au plus 10 % des postes ouverts par entreprise, candidats qualifiés à moins de 60 min.
   - Licenciement des derniers embauchés, au plus 20 % des titulaires par jour ; démission si un déménagement porte le trajet au-delà de 60 min.
   - Événements `embauche` et `licenciement`, avec leur cause.
3. **I-03-03 — Fermeture différée et reprise** (D-70 A à D-75 A ; commit 331b2c6).
   - Fermeture après 2 jours sous le seuil de trésorerie : titulaires licenciés, local vacant, plus de dégradation du bâtiment.
   - Reprise possible 2 jours plus tard, selon la demande du secteur ; un bâtiment neuf sans demande reste vacant.
4. **I-03-04 — Budget des ménages, consommation, stocks** (D-76 A à D-83 A ; commit aeb81d3).
   - Dépenses par poste (alimentation, énergie, transport, santé, éducation, loisirs) ; épargne, dette, mois de loyer dus ; événement `budget_menace`.
   - Les commerces encaissent la part captée des dépenses des quartiers voisins.
   - Stocks de biens et d'alimentation, prix bornés entre 0,8 et 1,2.
5. **I-03-05 — Impôt des entreprises sur le chiffre d'affaires** (D-84 A à D-86 A ; commit 519c920).
   - Impôt = taux voté × chiffre d'affaires × 0,35 × coefficient de calibrage ; un local vacant ne paie rien.
6. **Corrections de fin de lot** (D-87 A à D-91 A ; commit 4e621d5 et suivants), après la première série : voir §4.

## 3. Ce que le joueur voit changer depuis le lot L2

- **Emploi :** le chômage vient des entreprises. Une entreprise en perte réduit ses effectifs ; une entreprise qui ferme met ses salariés au chômage le jour même ; ils cherchent dès le lendemain.
- **Locaux :** un local fermé reste vacant (« Local vacant depuis N jours ») et peut être repris ; il ne se dégrade plus à cause de la faillite.
- **Fiche d'un local :** postes par niveau, titulaires.
- **Gestion :** « Fermetures ce mois » remplace « Faillites ce mois ».
- **Commerces :** leurs recettes suivent les dépenses des habitants du quartier et des quartiers voisins.
- **Budget de la ville :** l'impôt des entreprises suit leur chiffre d'affaires ; au basculement, la recette reste du même ordre (−18 % dans la ville d'essai).

## 4. Conditions de livraison du lot

### Première série et corrections

Une première série (journaux `journaux_L3/serie/essai_1`, `essai_2`) a trouvé :
- **une régression du lot**, corrigée (D-87 A) : une sauvegarde du format 10 se chargeait sans aucune entreprise (`test_i0109` s'arrêtait sur une erreur) ;
- **une décision d'embauche non déterministe**, corrigée (D-88 A) : la durée de trajet venait d'un cache d'itinéraires qui dépend de l'histoire de la session ;
- des erreurs dans les nouveaux tests du lot, corrigées (liste dans `L3_DECISIONS.md`, fin du tableau des corrections) ;
- deux constats ouverts au propriétaire : D-89 A et D-90 A (§7).

J'ai modifié `economy.gd` une fois pendant que la première série tournait (correctif D-87). Je l'ai vu aussitôt et j'ai arrêté cette série ; ses résultats n'ont servi qu'au diagnostic. La série finale a été lancée sur un code figé.

### Série finale

Code figé en 4e621d5 (étiquette `avant-serie-L3`), tests lancés un par un, en mode sans affichage. Journaux : `journaux_L3/serie/` (résumé : `resume.txt`).

**Tests nouveaux du lot :**

| Test | Résultat |
|---|---|
| `test_i0301` (entreprises, postes) | 21 réussis, 0 échec |
| `test_i0302` (recrutement, licenciement) | 11 réussis, **2 échecs** : T-ECO-02 sans cas à vérifier (0 ménage d'un seul actif parmi les licenciés) ; T-ECO-11, variation de 5,2 points sur 10 jours pour 5 au plus (une tendance lente, pas une oscillation). Test corrigé après la série (D-91 A) : 13 réussis, 0 échec. |
| `test_i0303` (fermeture, reprise) | 15 réussis, 0 échec |
| `test_i0304` (budget, consommation, stocks) | 12 réussis, **1 échec** : recettes des commerces 3 975 072 € contre 3 983 139 € captés (0,2 %) ; l'écart vient des entreprises fermées dans la journée, que le test comptait encore. Test corrigé après la série (recettes comparées aux seules entreprises ouvertes) : 12 réussis, 0 échec. |
| `test_i0305` (impôt des entreprises) | 4 réussis, 0 échec |

**Tests existants (28) :** 22 sans échec : `test_socle` 15, `test_i0101` 10, `test_i0102` 15, `test_i0103` 15, `test_i0104` 17, `test_i0106` 23, `test_i0107` 9, `test_i0108` 35, `test_i0109` 20, `test_i0110` 8, `test_i0111` 25, `test_i0202` 19, `test_i0204b` 8, `test_i0204c` 15, `test_etat`, `test_run`, `test_compat`, `test_phase2` 18, `test_phase3` 19, `test_phase3b` 26, `test_phase45` 29, `test_audit` (mesure).

6 avec des échecs. Aucun ne vient d'un défaut du code : chacun vérifie une hypothèse que le lot a rendue fausse.

| Test | Échec | Cause |
|---|---|---|
| `test_i0105` | jour rejoué : 3 événements nouveaux au lieu de 2 | Rejouer les étapes du jour relance aussi le recrutement, qui publie une `embauche`. La propriété vérifiée (seuls les nouveaux événements sont livrés) tient : 4 livraisons = 2 événements d'essai × 2 abonnés. |
| `test_i0201` | T-DEM-12 « emplois inchangés » : 2 382 contre 2 578 | La migration étape 6 (D-63 A) ne donne pas plus de postes qu'une entreprise n'en a : 196 personnes reprises sans poste libre, annoncées par la migration. |
| `test_i0203` | ménages pondérés : 0 événement à plusieurs copies | Depuis I-03-01, deux ménages ne fusionnent que si leurs membres ont la même entreprise, le même niveau et la même qualification (INV-03) : 3 ménages pondérés au lieu de 13 à 21 en L2 ; aucun décès ni naissance tiré sur eux en 30 jours. Aussi T-DEM-13 (29 ms) et T-DEM-09 (3,5 ‰), déjà connus en L2. |
| `test_i0204` | D-26 A : 1 transition au lieu de 2 au moins | Même cause : trop peu de ménages pondérés. |
| `test_i0205` | T-OBL-03 : 0 départ sur 20 | Le test met des ménages au chômage en libérant leurs postes ; le recrutement (étape 20) les réembauche le jour même, avant la démographie (étape 40). Ils ne sont plus chômeurs de longue durée. |
| `test_menages` | revenus : écart de 778 550 € | Le test recalcule les salaires avec le salaire du profil ; depuis I-03-01, chaque actif reçoit le salaire de son poste (T-ECO-07). T-ECO-16 prévoit sa mise à jour : test mis à jour après la série, 20 réussis, 0 échec. |

**Partie 2 :**
- T-INT-09 (deux processus, 30 jours) : **identiques**.
- Contrôle du code : 13 règles, 0 échec.
- `test_i0111_fenetre` sans affichage à ×40 : 8 réussis, 1 échec (T-PERF-07, pas du trafic −6,3 %). À ×40, le trafic avance par pas de 3 à 4 s et le premier plan n'est mesuré que sur 3 s : la comparaison n'a pas de sens à cette vitesse. La mesure de référence (×1) reste à faire sur le PC.
- `test_i0111_fenetre` avec fenêtre et `test_input` (écran virtuel) : plantage `propagate_notification()` (signal 11), le même qu'en L2, avec et sans le code du lot.

**Coût de la fin de journée** (sonde `outils/sondes/sonde_fin_de_jour.gd`, journal `journaux_L3/diagnostic/sonde_fin_de_jour.log`) :
- `test_audit` affiche 83 ms au lieu de 20 ms en L2. Sa ville vient d'être créée : 820 employés sur 5 784 actifs. En L2, tout le monde était employé dès l'arrivée ; en L3, les arrivants cherchent un poste dès le lendemain. Les 83 ms comprennent cette vague d'embauches.
- En régime établi (jour 31, 6 600 agents, 527 entreprises), la fin de journée coûte 41 à 43 ms, contre environ 20 ms en L2. Étape économie 17 ms (dont recrutement 2,4 ms et captation 1,3 ms) ; étape ménages 16 ms (budget quotidien). L'horloge répartit les étapes sur plusieurs images : la plus longue dure 17 ms.
- La cible de la spécification pour l'économie (≤ 3 ms) n'est pas tenue.

**Tests corrigés après la série, relancés un par un** (journaux `journaux_L3/relance/`, différentiels `journaux_L3/tests_adaptes/fin_de_lot_*.diff`) : `test_i0302` 13/13 (D-91 A), `test_i0304` 12/12, `test_menages` 20/20 (salaire du poste, T-ECO-16). Le code du jeu n'a pas changé depuis la série.

### Tests existants adaptés pendant le lot

Seulement là où la feuille de route le prévoit (T-ECO-16, I-03-03), avec justification et différentiel : `test_phase2`, `test_socle`, `test_i0109` (`journaux_L3/tests_adaptes/I-03-03_tests_existants.diff`). Aucun autre test existant n'a été modifié. `test_menages` (prévu par T-ECO-16) a été mis à jour après la série : un actif reçoit le salaire de son poste (`fin_de_lot_test_menages.diff`).

## 5. Sauvegardes

Le format reste 11 ; les nouvelles données sont des clés facultatives :
- personne : `skill`, `plevel`, `firm`, `hired`, `laid` ;
- ménage : `hh_savings`, `hh_debt`, `hh_arrears` (absentes : un mois de revenu d'épargne, D-79 A) ;
- local : `fid`, `fo`, `eo`, `ff`, `fc` ;
- section `economy` : stocks, prix, dépenses de la veille.

Migration étape 6 (I-03-01) pour les sauvegardes d'avant le lot ; règle D-87 A pour les locaux d'un format sans entreprises.

## 6. Décisions prises pendant le lot

Toutes dans `rapports/L3_DECISIONS.md`, avec leur raison :
- I-03-01 : D-56 A à D-63 A ;
- I-03-02 : D-64 A à D-69 A ;
- I-03-03 : D-70 A à D-75 A ;
- I-03-04 : D-76 A à D-83 A ;
- I-03-05 : D-84 A à D-86 A ;
- corrections de fin de lot : D-87 A à D-91 A.

## 7. Réserves et points ouverts

**À confirmer par le propriétaire :**
- D-84 A : coefficient de calibrage de l'impôt des entreprises (0,002).
- D-90 A : T-ECO-11 jugé sur une ville équilibrée.
- D-91 A : stabilité du chômage mesurée par les allers-retours ; scénario dédié pour T-ECO-02.

**Tests existants à adapter, hors de la liste de la feuille de route** (votre accord est nécessaire) :

| Test | Recommandation |
|---|---|
| `test_i0105` | Compter seulement les nouveaux événements d'essai le jour rejoué. |
| `test_i0201` | T-DEM-12 : emplois après migration = emplois du fichier − personnes sans poste libre annoncées par la migration. |
| `test_i0203` et `test_i0204` | Construire plus de ménages pondérés : ville de test avec moins d'agents (plafond plus bas), critères inchangés. |
| `test_i0205` | Fermer les postes libérés par le test (aucun poste vacant), pour garder des chômeurs de longue durée. |

**Constats signalés :**
- D-89 A : dans un même processus, avec l'arbre actif, deux chargements du même fichier divergent dès le premier jour, déjà avant L3.
- Coût de la fin de journée doublé (41 à 43 ms au lieu de 20 ms ; économie 17 ms, ménages 16 ms). Recommandation : une intervention d'optimisation dédiée avant L4.
- Déjà connus avant L3 : T-DEM-13 (29 ms), T-DEM-09 (natalité 3,5 ‰), plantage `propagate_notification()` sous écran virtuel.
- Reportés depuis L2, à faire sur le PC : `test_i0111_fenetre` à ×1 et avec fenêtre, `test_input`.

### Après la validation (16 déc.)

- D-84 A, D-90 A et D-91 A confirmés.
- `test_i0105`, `test_i0201`, `test_i0205` adaptés selon mes recommandations (détail : `L3_DECISIONS.md`, dernière section), non exécutés ici, à la demande du propriétaire.
- `test_i0203` et `test_i0204` : ma première recommandation ne marchait pas (sonde : 2 à 5 ménages pondérés quel que soit le plafond). Option A choisie par le propriétaire : le test fabrique ses 15 ménages pondérés comme la fusion du jeu, population inchangée (sonde : 19 pondérés, 4 030 → 4 030). Non exécutés ici. Restent dans `test_i0203` les échecs connus T-DEM-13 et T-DEM-09.
- Intervention d'optimisation de la fin de journée : à faire avant le lot L4.
- Sur le PC du propriétaire (menu « L », puis T-INT-09, fenêtre ×1 et avec fenêtre, `test_input`, contrôle du code).

## 8. Archive de fin de lot (décision P9-D2 A)

À la validation : étiquettes `L3` sur le commit de ce rapport ; archive `CITE-L3.zip` tirée de l'étiquette (`git archive`), avec son empreinte SHA-256 notée dans `ETAT_CONTINUITE.md`.
