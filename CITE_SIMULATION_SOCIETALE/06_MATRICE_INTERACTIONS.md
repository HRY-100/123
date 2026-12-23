# CITÉ — Phase 6 : Matrice des interactions sociétales

Rédigé le 10 décembre 2026. Base : révision 17 ; phases 1 à 4 et 5.1 à 5.8 validées ; modèle de temps décidé le 10 décembre (jour de 120 s, vrais mois de 28 à 31 jours, année de vie de 6 min = 3 jours de jeu).

Ce document assemble les interactions déjà décidées dans les huit dimensions. **Il n'ajoute aucune règle nouvelle** : chaque étape renvoie à la section de la phase 5 qui la définit. Là où cet assemblage révèle un manque ou un conflit, il est signalé (§9) et soumis au propriétaire.

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` : code existant (révision 17). **(nouveau)** : proposition. Les renvois « 5.2 C.6 » désignent une section d'un livrable validé.
- **J** = jour de l'événement ; **J+1** = jour suivant ; **M** = mois de l'événement ; **M+1** = clôture du mois suivant ; **an** = année de vie (3 jours).
- **[PI]** : paramètre initial ; **[DÉC]** : décision du propriétaire.

---

## 1. Règles de propagation

1. **Un seul écrivain par donnée** (P4). Une dimension ne modifie jamais les données d'une autre : elle publie un événement ou appelle une fonction exposée (crochet) par le propriétaire de la donnée.
2. **Ordre quotidien fixe** (horloge, P4). Les abonnés sont appelés dans l'ordre des priorités (§2).
3. **Règle de livraison déterministe** (cahier §11 : « soit consommés dans une file dédiée au même cycle, soit reportés au cycle suivant ») :
   - un événement publié à la priorité *p* est traité **le jour même** par les abonnés de priorité > *p* ;
   - il est traité **le lendemain** (J+1) par les abonnés de priorité ≤ *p* ;
   - au sein d'une même priorité, l'ordre est celui de publication.
4. **Pas de conséquence artificielle instantanée** (prompt maître, phase 6). Un effet qui demande du temps passe par un **état** (au chômage depuis, impayé depuis, chantier, file d'attente, lissage) et ne se produit qu'au terme de sa durée.
5. **Lissage** des indicateurs qui pilotent des décisions : satisfaction (inertie de 20 % par jour, 5.6 C.7), valeur foncière (2 % par jour, 5.3), opinion (30 jours avec biais de récence, 5.8 C.5).
6. **Agrégation** : les événements de masse (trajets, liens, demandes de service) sont agrégés par jour et par lieu, jamais publiés un par un (5.4 J, 5.5 J, 5.6 J).

---

## 2. Ordre consolidé du cycle

### 2.1 Passe horaire (effets urbains, P4-D1)

Émissions → air (dépôt, diffusion, vent) → bruit de jour ou de nuit (5.7 C.2, C.4) → couvertures et accès (5.4 C.2) → satisfaction (5.6 C.7). Génération des trajets et activités dans `citizens._process` (5.5 C.1, 5.6 C.3).

### 2.2 Horloge quotidienne

| Priorité | Étape | Livrable |
|---|---|---|
| 10 | Usure des bâtiments, statuts d'occupation | P4, 5.3 |
| 15 | Climat : météo du jour, épisodes | 5.7 C.5, C.6 |
| 20 | Économie : production, ventes (dépenses de la veille), stocks, commandes, fermetures, licenciements, salaires publics | 5.2, 5.4 C.1, 5.5 C.7 |
| 25 | Recrutement (postes privés et publics) | 5.2, 5.4 C.8 |
| 30 | Ménages : budget (au mois), aides, impayés, précarité | 5.2, 5.3, 5.4 C.6 |
| 40 | Démographie : naissances, décès, vieillissement, formations, départs, arrivées | 5.1 |
| 45 | Services : cartes d'accès, affectations, files, consultations, pannes | 5.4 |
| 50 | Secours et flotte | 5.4 C.5 |
| 55 | Mobilité : congestion par quartier, accessibilité, modes habituels | 5.5 |
| 60 | Événements de seuil (congestion, surcharge) | 5.5 J |
| 65 | Social : liens, isolement, participation, plaintes, événements collectifs | 5.6 |
| 70 | Indicateurs : satisfaction par dimension, `b.sat`, `_avg_sat` | 5.6 C.7 |
| 75 | Environnement : sols, plans d'eau, exposition | 5.7 |
| 78 | Gouvernance (jour) : dossiers, tranches, opinion, revendications, promesses, crises, fin de partie | 5.8 |
| 79 | Gouvernance (fin de mois) : clôture du grand livre, impôts différés, politiques, élection | 5.8 |
| 80 | Interface | P4 |

### 2.3 Écart avec l'ordre indicatif du cahier

Le cahier §11 propose : démographie → emploi et revenus → logement → déplacements → services → environnement → quartiers → gouvernance. L'ordre retenu en phase 4 place **l'économie (20) avant la démographie (40)**. Raison : les décisions démographiques (départ pour chômage, décohabitation selon le loyer abordable, naissance selon les ressources) lisent les revenus et les emplois **du jour**. Avec la règle du §1.3, une naissance ou une arrivée du jour J n'agit sur l'emploi qu'à J+1, ce qui est réaliste (un arrivant cherche un emploi le lendemain). L'ordre reste déterministe et documenté, comme le demande le cahier.

---

## 3. Matrice de synthèse (8 × 8)

Lignes : système déclencheur. Colonnes : système destinataire. Chaque case renvoie aux fiches du §4.

| De ↓ / Vers → | Démographie | Économie | Logement | Services | Mobilité | Vie sociale | Environnement | Gouvernance |
|---|---|---|---|---|---|---|---|---|
| **Démographie** | — | I-01 actifs, demande | I-02 recherche, décohabitation | I-03 besoins par âge | I-04 trajets créés | I-05 liens rompus | I-06 vulnérabilité | I-07 groupes, électeurs |
| **Économie** | I-08 départ pour chômage | — | I-09 revenus → effort | I-10 postes publics, aides | I-11 trajets travail, livraisons | I-12 dimensions emploi et finances | I-13 émissions industrielles | I-14 impôts |
| **Logement** | I-15 capacité d'accueil | I-16 loyer → budget | — | I-17 aide logement, foyers | I-18 lieu de départ des trajets | I-19 dimension logement | I-20 chauffage, inondation | I-21 impôt foncier, revendication |
| **Services** | I-22 santé → mortalité | I-23 éducation → qualification | I-24 couverture → foncier | — | I-25 trajets école et santé | I-26 dimension services | — | I-27 dépenses, crises |
| **Mobilité** | — | I-28 trajet → recrutement, ruptures | I-29 accessibilité → qualité | I-30 secours retardés | — | I-31 trajets longs, isolement | I-32 émissions, bruit | I-33 recettes bus |
| **Vie sociale** | I-34 attachement → départs | I-35 sorties → ventes | I-36 stress → déménagement | I-37 isolement → santé | I-38 activités → trajets | — | — | I-39 plaintes → opinion |
| **Environnement** | I-40 exposition → mortalité | I-41 sols → agriculture | I-42 crue → PV | I-43 exposition → soins, demande d'énergie | I-44 crue → routes | I-45 dimension environnement, plaintes | — | I-46 crises climatiques |
| **Gouvernance** | I-47 impôt → attractivité | I-48 commandes publiques, impôt | I-49 politiques de logement | I-50 budgets, effectifs | I-51 tarifs, fréquences | I-52 humeur, fêtes | I-53 plantations, dépollution | — |

---

## 4. Fiches d'interaction

Colonnes : (1) déclencheur, (2) événement, (3) données, (4) destinataire, (5) traitement, (6) immédiat, (7) différé, (8) indicateurs, (9) tests, (10) fichiers.

### 4.1 Depuis la démographie (5.1)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-01 | Démographie | `passage_age` (élève → actif), `arrivee` | `pid`, statut | Économie | Nouveau demandeur d'emploi (5.2 C.3) | Candidat dès J+1 | Embauche selon postes et trajet | Chômage, actifs | T-DEM, T-ECO-03 | `demography.gd`, `economy.gd` |
| I-02 | Démographie | `menage_forme`, `menage_separe` | `hid`, taille | Logement | Recherche multicritère (5.3 C.5) | Ménage en recherche | Installation, ou départ après échecs | Vacance, tension | T-LOG-05 | `demography.gd`, `citizens.gd` |
| I-03 | Démographie | `naissance`, `passage_age` | âge, quartier | Services | Besoins crèche, école, soins (5.4 C.3, C.4) | Demande comptée | Liste d'attente si places manquent | Couverture, attente | T-SER-01 | `institutions.gd` |
| I-04 | Démographie | `arrivee`, `depart`, `deces` | `pid` | Mobilité | Agents créés ou retirés (5.5 C.1) | Trajets dès le jour ouvré suivant | Congestion | Part modale, trajets | T-MOB-01 | `citizens.gd` |
| I-05 | Démographie | `deces`, `depart` | `pid` | Vie sociale | Liens rompus (5.6 C.2) | Liens retirés | Isolement des proches | Isolement | T-SOC-03 | `social.gd` |
| I-06 | Démographie | âge (lecture) | âge | Environnement | Vulnérabilité (5.7 C.8) | — | Risque sanitaire | Risque simulé | T-ENV-03 | `environment.gd` |
| I-07 | Démographie | statuts (lecture) | âge, ménage | Gouvernance | Appartenance aux groupes (5.8 C.5) | — | Poids électoraux | Opinion par groupe | T-GOV-15 | `governance.gd`, `politics.gd` |

### 4.2 Depuis l'économie (5.2)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-08 | Économie | `licenciement` | `pid`, `hid`, date | Démographie | `unemp_since` ; départ si tous les actifs au chômage > 1 an (5.1 C.7) | — | Départ possible à partir de J+3, probabilité 0,25 par an | Solde migratoire | T-DEM | `demography.gd` |
| I-09 | Économie | revenus du mois (lecture au mois) | revenu du ménage | Logement | Taux d'effort, aide au logement (5.3) | Difficulté si effort > 0,33 | Impayé, procédure, expulsion (≥ 4 mois) | Ménages en difficulté | T-LOG-01, T-LOG-08 | `households.gd` |
| I-10 | Économie | postes publics ; revenus | effectifs ; revenu par UC | Services | Effectif des institutions (5.4 C.1) ; éligibilité aux aides (5.4 C.6) | — | Capacité selon effectif ; aides au mois suivant | Couverture, éligibles | T-SER-03, T-SER-04 | `institutions.gd`, `aid_programs.gd` |
| I-11 | Économie | `embauche`, `licenciement` ; commandes | lieu de travail ; stocks | Mobilité | Trajets travail (5.5 C.1) ; livraisons (5.5 C.7) | Trajets dès le jour ouvré suivant | Congestion ; ruptures si retard | Trajets, livraisons à l'heure | T-MOB-01, T-MOB-10 | `citizens.gd`, `logistics.gd` |
| I-12 | Économie | revenus, emploi (lecture) | budget, statut | Vie sociale | Dimensions emploi et finances, stress (5.6 C.7) | — | Inertie de 20 % par jour | Satisfaction | T-SOC-04 | `social.gd` |
| I-13 | Économie | activité des industries | activité | Environnement | Émissions selon l'activité (5.7 C.1) | Émission de l'heure | Air persistant, sols | Qualité de l'air | T-ENV-01 | `environment.gd` |
| I-14 | Économie | chiffre d'affaires | CA par entreprise | Gouvernance | Impôt des entreprises (5.2, 5.8 C.2) | — | Recette à la clôture du mois | Recettes | T-GOV-06 | `ledger.gd` |

### 4.3 Depuis le logement (5.3)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-15 | Logement | logements vacants (lecture) | vacance par type | Démographie | Arrivée seulement avec un logement (5.1 C.7) | — | Arrivées | Solde migratoire | T-DEM | `demography.gd` |
| I-16 | Logement | `loyer_modifie` | loyer du bail | Économie | Poste loyer du budget (5.2 C.5) | — | Reste à vivre au mois | Effort | T-ECO | `households.gd` |
| I-17 | Logement | `menage_en_difficulte`, `expulsion`, `sans_abri` | `hid`, état | Services | Aide d'urgence, aide au logement, foyer (5.4 C.6) | Éligibilité | Versement au mois ; place en foyer si libre | Éligibles non couverts | T-SER-15 | `aid_programs.gd`, `city_life.gd` |
| I-18 | Logement | `demenagement` | origine, destination | Mobilité | Mode habituel réévalué (5.5 C.4) | — | Nouveaux trajets | Temps de trajet | T-MOB-07 | `mobility.gd` |
| I-19 | Logement | qualité, effort (lecture) | qualité | Vie sociale | Dimension logement (5.6 C.7) | — | Inertie | Satisfaction | T-SOC-04 | `social.gd` |
| I-20 | Logement | génération, perméabilité (lecture) | génération | Environnement | Chauffage (5.7 C.1), perméabilité (5.7 C.7) | — | Air d'hiver ; risque de crue | Air, risque | T-ENV-09 | `environment.gd` |
| I-21 | Logement | valeur foncière, effort (lecture) | valeur, effort | Gouvernance | Impôt foncier (5.8 C.2) ; revendication « logement cher » (5.8 C.6) | — | Recette au mois ; vote | Recettes, revendications | T-GOV-15 | `ledger.gd`, `politics.gd` |

### 4.4 Depuis les services (5.4)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-22 | Services | `EmergencyResponseCompleted` ; santé (lecture) | résultat, `santé` | Démographie | Décès par incident plafonnés (5.1 C.4 bis) ; mortalité pondérée (5.4 C.4) | Décès éventuel | Espérance de vie | Décès, e0 | T-SER-11 | `dispatch.gd`, `demography.gd` |
| I-23 | Services | fin de scolarité (18 ans) | `edu` | Économie | Qualification (5.4 C.3, 5.2 C.2) | — | Main-d'œuvre qualifiée 45 jours plus tard | Qualifications | T-SER-08 | `institutions.gd`, `economy.gd` |
| I-24 | Services | couverture (lecture) | couverture par case | Logement | Valeur d'usage (5.3) | — | Lissage de 2 % par jour | Valeur foncière | T-LOG | `city_life.gd` |
| I-25 | Services | affectations, consultations | école, clinique | Mobilité | Trajets école et santé (5.5 C.1) | Trajet le jour de la consultation | Fréquentation | Trajets par motif | T-MOB | `citizens.gd` |
| I-26 | Services | attente, délais (lecture) | attente | Vie sociale | Dimension services ; plainte si seuil (5.6 C.8) | — | Plainte après le seuil | Plaintes | T-SOC-08 | `social.gd` |
| I-27 | Services | dépenses, pannes | coûts ; `OutageStarted` | Gouvernance | Grand livre ; déclaration de crise possible (5.8 C.8) | Écriture | Crise si panne longue | Dépenses | T-GOV-06 | `ledger.gd`, `governance.gd` |

### 4.5 Depuis la mobilité (5.5)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-28 | Mobilité | durée de trajet ; `DeliveryFailed` | minutes ; commande | Économie | Recrutement selon le trajet (5.2 C.3) ; rupture de stock (5.5 C.7) | — | Ventes en baisse | Postes vacants, ruptures | T-MOB-10 | `economy.gd`, `logistics.gd` |
| I-29 | Mobilité | accessibilité (lecture) | accès par profil | Logement | Qualité et recherche (5.3) | — | Valeur foncière | Accès | T-MOB-11 | `citizens.gd` |
| I-30 | Mobilité | congestion, cellules bloquées | vitesses par quartier | Services | Délai d'intervention (5.4 C.5) | Détour | Décès par incident plafonnés | Délais | T-MOB-04 | `dispatch.gd` |
| I-31 | Mobilité | temps de trajet, accès (lecture) | minutes, accès | Vie sociale | Part trajet de l'emploi ; isolement (5.6 C.6, C.7) | — | Inertie | Satisfaction, isolement | T-SOC-07 | `social.gd` |
| I-32 | Mobilité | véhicules-km par quartier | véh-km | Environnement | Émissions, bruit (5.7 C.1, C.4) | Émission de l'heure | Air persistant | Air, bruit | T-ENV | `environment.gd` |
| I-33 | Mobilité | montées et tarif | voyageurs × tarif | Gouvernance | Recettes du bus à l'échelle de jeu (5.5 C.5) | — | Recette au mois | Recettes | T-GOV-06 | `ledger.gd` |

### 4.6 Depuis la vie sociale (5.6)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-34 | Vie sociale | attachement, satisfaction (lecture) | préférence, `b.sat` | Démographie | Frein ou motif de départ (5.1 C.7) | — | Départs | Solde migratoire | T-SOC-05 | `demography.gd` |
| I-35 | Vie sociale | `SocialActivityAttended` | fréquentation par lieu | Économie | Recettes des commerces (5.2) | — | Ventes le lendemain | CA | T-SOC-01 | `economy.gd` |
| I-36 | Vie sociale | stress (lecture) | stress | Logement | Probabilité de déménager + 30 % (5.6 C.7) | — | Déménagement | Mobilité résidentielle | T-SOC | `citizens.gd` |
| I-37 | Vie sociale | isolement, stress (lecture) | isolement | Services | Santé − 0,01 par jour en risque élevé ; besoin de soins (5.6 C.6) | — | Consultations | Santé | T-SOC-07 | `institutions.gd` |
| I-38 | Vie sociale | choix d'activité | lieu, heure | Mobilité | Trajets de loisirs (5.5 C.1) | Trajet | Fréquentation | Trajets loisirs | T-SOC-02 | `citizens.gd` |
| I-39 | Vie sociale | `NeighborhoodComplaint`, `TensionRaised` | cause, quartier | Gouvernance | Revendications, pétitions, opinion (5.8 C.6, C.7) | Revendication affichée | Pétition à 15 jours, manifestation | Opinion, plaintes | T-GOV-15 | `politics.gd`, `governance.gd` |

### 4.7 Depuis l'environnement (5.7)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-40 | Environnement | `expo` (lecture) | exposition | Démographie | Via la santé (5.4 C.4) : mortalité pondérée | — | Lent | e0 par quartier | T-ENV-03 | `institutions.gd` |
| I-41 | Environnement | sols (lecture) | pollution du sol | Économie | Agriculture − 30 % (5.7 C.3) | — | Production | CA agricole | T-ENV | `economy.gd` |
| I-42 | Environnement | `FloodRiskChanged` | cases inondées | Logement | PV − 10 (D2) | Dégât | Abandon possible | PV | T-ENV-09 | `city_life.gd` |
| I-43 | Environnement | `expo`, `HeatwaveStarted` | exposition ; T | Services | Besoins de soins (5.7 C.8) ; demande d'électricité + 15 % (5.7 C.6) | Demande | Files, pannes | Attente, pannes | T-ENV-08 | `institutions.gd` |
| I-44 | Environnement | cases inondées | cellules | Mobilité | Cellules bloquées (5.5 C.6) | Détours | Retards | Congestion | T-MOB-04 | `mobility.gd` |
| I-45 | Environnement | air, bruit (lecture) | calques | Vie sociale | Dimension environnement ; plaintes (5.6 C.8) | — | Plainte après 3 jours | Plaintes | T-SOC-08 | `social.gd` |
| I-46 | Environnement | épisodes | type, durée | Gouvernance | Crise déclarable (5.8 C.8) | — | Opinion selon la gestion | Opinion | T-GOV | `governance.gd` |

### 4.8 Depuis la gouvernance (5.8)

| ID | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| I-47 | Gouvernance | `TaxRateChanged` | taux | Démographie | Attractivité − 2 % par point au-delà de 9 (5.8 C.2) | — | Après 1 mois | Arrivées | T-GOV-07 | `demography.gd` |
| I-48 | Gouvernance | `PolicyStarted` (travaux) ; impôt | commande ; taux | Économie | Commandes à « Bâtiment et travaux » ; charges (5.8 C.3, C.2) | Commande | Embauches, CA | Emplois | T-GOV-04 | `economy.gd` |
| I-49 | Gouvernance | `PolicyStarted` (logement) | paramètres | Logement | Rénovation subventionnée, logements sociaux (5.3) | Instruction | Qualité, offre sociale | Qualité, éligibles logés | T-GOV-01, T-GOV-02 | `citizens.gd`, `city_life.gd` |
| I-50 | Gouvernance | `BudgetAllocated` | budgets, postes | Services | Agents requis, capacité (5.4 C.1, C.8) | Postes ouverts | Capacité après recrutement | Couverture | T-SER-03 | `institutions.gd` |
| I-51 | Gouvernance | politique transport | tarif, bus | Mobilité | Coût généralisé (5.5 C.4, C.5) | — | Report modal au mois (mode habituel) | Part modale | T-MOB-03 | `fleet.gd`, `mobility.gd` |
| I-52 | Gouvernance | décisions, fêtes | humeur ; événement | Vie sociale | `social.add_mood` ; événement collectif (5.6 C.9, C.10) | Humeur | Liens, cohésion | Satisfaction | T-SOC-11 | `social.gd` |
| I-53 | Gouvernance | politique environnement | verdure, perméabilité | Environnement | Crochets (5.7 C.7) | Chantier | Air, chaleur, crues | Air, risque | T-ENV-04 | `environment.gd` |

---

## 5. Exemple obligatoire : fermeture d'une entreprise

Chaîne du cahier §10 : « Fermeture → postes supprimés → chômage et revenus modifiés → consommation réduite → demande sociale et migrations possibles → recettes fiscales affectées. » Contrôles du cahier : pas de double licenciement ; liens valides ; effets différés ; sauvegarde et rechargement.

Hypothèse de lecture : un commerce de 12 salariés ferme le jour J, un 10 du mois.

| Étape | Quand | Mécanisme identifiable | Événement | Fichier | Test |
|---|---|---|---|---|---|
| 1. L'entreprise cesse son activité | J, priorité 20 | Trésorerie < `CASH_FAIL` (−0,5 mois de charges, `economy.gd`) ; état « fermée » (5.2 C.6) | `entreprise_fermee` (`fid`, `bld`, emplois perdus) | `economy.gd` | T-ECO |
| 2. Les emplois deviennent indisponibles | J, priorité 20 | Pools de postes de l'entreprise supprimés ; local **vacant** (D2), sans dégradation directe (l'appel `_degrade`, `economy.gd:240`, est retiré) | — | `economy.gd`, `city_life.gd` | T-ECO |
| 3. Les salariés perdent leur emploi | J, priorité 20 | Pour chaque titulaire : statut chômeur, `unemp_since` = J (5.1 E) ; **une seule fois** : le licenciement vérifie que la personne est encore titulaire de ce poste | `licenciement` × 12 (cause = la fermeture) | `economy.gd` | T-INT-01 |
| 4. Ils cherchent un emploi | à partir de J+1, priorité 25 | Candidats au recrutement (5.2 C.3) ; pas le jour même (§1.3, priorité 25 > 20, mais l'éligibilité commence à J+1 pour éviter un réembauchage instantané) | `embauche` éventuelle | `economy.gd` | T-INT-01 |
| 5. Les déplacements domicile-travail évoluent | prochain jour ouvré | `_step_agent` ne génère plus de trajet travail (pas de lieu de travail) (5.5 C.1) ; trafic et stationnement baissent près du local | `TripGenerated` agrégé | `citizens.gd` | T-MOB-01 |
| 6. Le chômage local évolue | J+1 | Chômage du quartier recalculé (passe quotidienne, `_fx_quarter_unemp`, `city_life.gd:1191`) | — | `city_life.gd` | T-INT-01 |
| 7. Les revenus des ménages diminuent | clôture de M (priorité 30) | Salaire du mois au prorata des jours travaillés (5.2 C.5) ; **AID_UNEMP** ouverte au mois M+1 (programme national, hors trésorerie, 5.4 C.6) : 950 € au lieu du salaire | `AidGranted` agrégé | `households.gd`, `aid_programs.gd` | T-SER-04 |
| 8. La consommation baisse | à partir de M+1 | Budget du ménage recalculé : postes loisirs et habillement réduits d'abord (5.2 C.5) ; dépenses → recettes des commerces **le lendemain** | — | `households.gd`, `economy.gd` | T-INT-01 |
| 9. La demande des commerces voisins baisse | jours suivants | Indice de demande du secteur dans le quartier (5.2 C.7) ; activité amortie (`ea`, 5.2 O) ; une nouvelle fermeture n'arrive que si la trésorerie tombe sous le seuil | — | `economy.gd` | T-ECO |
| 10. Les difficultés de loyer peuvent augmenter | clôture de M | Taux d'effort > 0,33 : état « Difficulté » (5.3) ; « Impayé » seulement si la dette dépasse 2 mois de loyer (au plus tôt M+2) ; « Procédure » 3 mois ; « Expulsion » 1 mois | `menage_en_difficulte` | `households.gd` | T-LOG-01, T-LOG-08 |
| 11. Les besoins d'aide sociale progressent | M+1 et suivants | Aide au logement recalculée ; AIDE_URGENCE (municipale, plafonnée) pour Difficulté et Impayé ; AID_MIN si le revenu passe sous 600 € (5.4 C.6) | `AidGranted` | `aid_programs.gd`, `ledger.gd` | T-SER-15 |
| 12. La satisfaction baisse | J+1, lissée | Dimensions emploi et finances (5.6 C.7), inertie de 20 % par jour | — | `social.gd` | T-SOC-04 |
| 13. Des migrations sont possibles | à partir de J+3 | Ménage dont tous les actifs sont au chômage depuis plus d'1 an de vie : départ avec une probabilité de 0,25 par an (5.1 C.7) ; plafond de 2 % des ménages par an | `depart` | `demography.gd` | T-DEM |
| 14. Les recettes fiscales diminuent | clôture de M | Plus d'impôt des entreprises sur le CA de ce commerce (5.2, 5.8 C.2) ; impôt foncier du local toujours dû par le propriétaire ; impôt des ménages baisse seulement avec les départs | `budget` (clôture) | `ledger.gd` | T-GOV-06 |
| 15. L'opinion réagit | J+1, lissée sur 30 jours | Revendication « chômage » dans le quartier (5.8 C.6) ; approbation des actifs et des commerçants | — | `politics.gd` | T-GOV-15 |
| 16. Le local peut reprendre | à partir de J+2 | `REOPEN_MIN` = 2 jours ; probabilité quotidienne 0,15 × indice de demande (5.2 C.6) | `entreprise_ouverte` | `economy.gd` | T-ECO |
| 17. Le local s'use s'il reste vide | jours suivants | Usure de vacance (5.3), abandon si vacant > 6 jours et PV < 30 | `logement_degrade` | `city_life.gd` | T-LOG |

**Contrôles.**
- *Pas de double licenciement* : l'économie est le seul écrivain des postes ; le licenciement est idempotent (étape 3).
- *Liens valides* : identifiants stables du registre ; après la fermeture, aucune personne ne pointe vers un poste ou un `fid` fermé (vérification T-INT-01).
- *Effets différés* : revenus au mois, impayés à 2 mois, procédure à 3 mois, départs à partir de 1 an de vie.
- *Sauvegarde et rechargement* : sauvegarde à J+1, rechargement, 30 jours simulés ; empreinte de l'état identique à une partie non interrompue (T-INT-06).

---

## 6. Les quatre autres scénarios du cahier

### 6.1 Nouveau quartier

| Étape | Quand | Mécanisme | Livrable |
|---|---|---|---|
| Travaux | J0 | Zonage et chantier (`b.build`) ; tranches si équipement > 5 000 | 5.8 C.1 |
| Logements et services ajoutés | fin de chantier | Logements par type (5.3 C.1) ; institutions sans effectif | 5.3, 5.4 C.8 |
| Capacité d'accueil | fin de chantier | Logements vacants | 5.3 |
| Arrivée de ménages | jours suivants | Demande d'arrivée bornée, **seulement avec un logement** | 5.1 C.7 |
| Besoins scolaires, médicaux, transport | J+1 de chaque arrivée | Affectations, files, trajets | 5.4, 5.5 |
| Services effectifs | après recrutement (≤ 20 % des postes par jour) | Taux d'effectif | 5.4 C.8 |
| Commerces et emplois si demande | jours suivants | Indice de demande du quartier → ouverture | 5.2 C.7 |

Contrôles : délais ; capacité ; accessibilité par le réseau ; aucune personne sans ménage ni logement (T-INT-02).

### 6.2 Canicule

| Étape | Quand | Mécanisme | Livrable |
|---|---|---|---|
| Épisode | été, T max > 33 °C 3 jours de suite | `HeatwaveStarted` (réglage « Réduits » par défaut, grâce de 30 jours) | 5.7 C.6 |
| Exposition | chaque jour | Îlot de chaleur par case, `chaleur_excès` × vulnérabilité (75 ans et plus, isolés, à la rue) | 5.7 C.7, C.8 |
| Besoins énergétiques | J | Demande d'électricité + 15 % | 5.7 C.6 |
| Besoins sanitaires | J et suivants | Besoins de soins en hausse | 5.4 C.4 |
| Surcharge des services | J+1 et suivants | Files de clinique, pannes possibles | 5.4 C.4, C.7 |
| Mesures municipales | décision du joueur | Crise déclarée, budgets d'urgence, dilemme « canicule » (texte sans organisme réel) | 5.8 C.3, C.8 |
| Évolution de l'exposition | fin de l'épisode | Exposition retombe ; plantations à long terme | 5.7 C.7 |

Contrôles : seuils, durée, vulnérabilité, capacité, coûts (T-INT-03).

### 6.3 Nouvelle ligne de transport

| Étape | Quand | Mécanisme | Livrable |
|---|---|---|---|
| Mise en service | J0 | Ligne et bus réglés ; `NetworkChanged` | 5.5 C.5 |
| Coût des trajets modifié | J0 | Coût généralisé des paires desservies | 5.5 C.4 |
| Accessibilité | J+1 | Emplois accessibles en 30 min sans voiture | 5.5 C.8 |
| Choix modaux | trajets ponctuels dès J+1 ; mode habituel réévalué sur `NetworkChanged` | Logit | 5.5 C.4 |
| Fréquentation, congestion, émissions | jours suivants | Montées, vitesse par quartier, véhicules-km | 5.5, 5.7 |

Contrôles : capacité, temps, itinéraires valides, disponibilité réelle (le bus n'est proposé qu'avec une liaison) (T-INT-04).

### 6.4 Politique de logement

| Étape | Quand | Mécanisme | Livrable |
|---|---|---|---|
| Aide ou construction | décision | Politique (catalogue) ; dossier à l'Urbanisme | 5.8 C.3, C.4 |
| Offre ou coût modifié | fin d'instruction, puis chantier | Logements sociaux livrés, aide versée au mois | 5.3, 5.4 C.6 |
| Relogement des éligibles | jours suivants | Recherche multicritère, plafond de ressources | 5.3 C.5, P5.3-D4 |
| Composition des quartiers et demande de services | jours suivants | Arrivées, affectations | 5.1, 5.4 |
| Résultat mesuré | fin de la politique | Écart à la projection | 5.8 C.3 |

Contrôles : éligibilité, budget, délai, équité territoriale (T-INT-05).

---

## 7. Boucles de rétroaction et amortisseurs

| Boucle | Sens | Amortisseurs déjà décidés |
|---|---|---|
| Fermetures → chômage → consommation → fermetures | renforçante (récession) | Aides chômage qui soutiennent la consommation (5.4) ; activité amortie, prix bornés, licenciements plafonnés (5.2 O) ; reprise des locaux (5.2 C.6) |
| Chômage → impayés → expulsions → rue → santé | renforçante | Procédure d'au moins 4 mois ; aides ; foyers (5.3, 5.4) |
| Satisfaction → attractivité → population → exigence | équilibrante | Exigence progressive jusqu'à 25 000 habitants (réglage du 4 décembre) ; recalage du moral (5.6) |
| Congestion → report modal → moins de congestion | équilibrante | Mode habituel réévalué au mois (5.5) |
| Services saturés → attentes → départs → moins de demande | équilibrante | Délais de recrutement (5.4 C.8) |
| Pollution → plaintes → mesures → moins de pollution | équilibrante | Délais de résolution (5.6 C.8) ; politiques (5.8) |
| Mauvaise opinion → nouvelle majorité → nouvelle direction | équilibrante | Pas de fin de partie (P5.8-D6) ; objectifs du mandat |
| Faillite → tutelle → impôts relevés → redressement | équilibrante | Tutelle, fin seulement après 12 mois sans redressement (P5.8-D7) |

Test associé : T-INT-07 (stabilité sur 360 jours de jeu sans intervention : pas d'oscillation de période < 10 jours ni d'effondrement non expliqué).

---

## 8. Catalogue consolidé des événements

| `kind` | Émetteur | Principaux abonnés |
|---|---|---|
| `naissance`, `deces`, `passage_age`, `menage_forme`, `menage_separe`, `arrivee`, `depart`, `demenagement` | démographie (5.1) | économie, logement, services, mobilité, social, gouvernance |
| `entreprise_ouverte`, `entreprise_fermee`, `offres`, `embauche`, `licenciement`, `salaire_modifie`, `budget_menace` | économie (5.2) | démographie, ménages, mobilité, social, gouvernance |
| `logement_vacant`, `loyer_modifie`, `logement_degrade`, `abandon`, `condamnation`, `demolition`, `menage_en_difficulte`, `expulsion`, `sans_abri` | logement (5.3) | démographie, services (aides, foyers), social, gouvernance |
| `InstitutionCapacityChanged`, `ServiceDemandCreated`, `ServiceOverloaded`, `AidGranted`, `AidEnded`, `IncidentReported`, `EmergencyResponseCompleted`, `OutageStarted`, `OutageEnded` | services (5.4) | démographie, mobilité, social, gouvernance |
| `TripGenerated`, `TripDelayed`, `TransitOverloaded`, `RoadCongestionChanged`, `DeliveryFailed`, `NetworkChanged`, `CarOwnershipChanged` | mobilité (5.5) | économie, services, social, environnement |
| `RelationshipCreated`, `SocialActivityAttended`, `IsolationRiskChanged`, `NeighborhoodComplaint`, `ComplaintResolved`, `TensionRaised`, `PublicEventStarted`, `PublicEventEnded` | social (5.6) | économie, gouvernance |
| `EmissionProduced`, `PollutionThresholdExceeded`, `HeatwaveStarted`, `HeatwaveEnded`, `FloodRiskChanged`, `WaterQualityChanged`, `HealthRiskChanged`, `DroughtStarted` | environnement, climat (5.7) | services, logement, mobilité, social, gouvernance |
| `BudgetAllocated`, `TaxRateChanged`, `PolicyStarted`, `PolicyOutcomeMeasured`, `ElectionHeld`, `CampaignStarted`, `PollPublished`, `PromiseKept`, `PromiseBroken`, `PartyFounded`, `CrisisDeclared`, `CrisisEnded`, `TutelleStarted`, `TutelleEnded`, `ConsultationHeld`, `PetitionFiled`, `ProtestHeld`, `GameOver` | gouvernance (5.8) | toutes les dimensions selon les crochets |

Format commun (P4) : `kind/day/src/ids/vals/cause/text`. Le champ `cause` relie chaque événement à celui qui l'a provoqué : la chaîne du §5 se lit en remontant les `cause`.

---

## 9. Manques et conflits relevés par l'assemblage

| N° | Constat | Proposition |
|---|---|---|
| M1 | 5.1 C.7 exprime le chômage de longue durée en années de vie (1 an = 3 jours) alors que les aides chômage (5.4) durent 24 **mois** de jeu : un ménage peut partir pour chômage bien avant la fin de ses droits | Garder les deux : la durée des droits est administrative (mois), le découragement est vécu (années de vie). Le départ reste plafonné à 2 % des ménages par an. Décidé (P6-D1 A) |
| M2 | Avec les vrais mois (28 à 31 jours), les flux mensuels doivent être proratisés ; la règle du §1.3 suppose une clôture de mois à un jour précis | La clôture a lieu le dernier jour du mois, priorité 79 ; les versements quotidiens (1/30 aujourd'hui, `city_life.gd:193`) deviennent 1/nombre de jours du mois |
| M3 | Le rattrapage d'absence (décision du 10 déc.) met en « mode prudent » le climat, les crises et les décisions : certaines chaînes (canicule, crise) ne doivent pas démarrer pendant le rattrapage | L'horloge porte un drapeau `catching_up` lu par le climat et la gouvernance ; les autres chaînes tournent normalement |
| M4 | Les recettes du bus et les aides municipales utilisent `ECHELLE_SOCIALE` ; l'impôt foncier et l'impôt des entreprises sont à l'échelle de jeu sans facteur explicite | Documenter un facteur d'échelle unique pour tous les flux en euros réels qui entrent dans la caisse (phase 7, calibrage) |

---

## 10. Tests d'intégration

**Tests proposés, aucun exécuté.** Ils deviennent des tests sans affichage (comme `test_phase45`), sur une ville de référence.

| ID | Scénario | Critère |
|---|---|---|
| T-INT-01 | Fermeture d'entreprise (§5) | Les 17 étapes observées dans l'ordre et aux délais indiqués ; aucun double licenciement ; aucun lien invalide |
| T-INT-02 | Nouveau quartier (§6.1) | Arrivées seulement après la fin des chantiers ; aucune personne sans ménage ni logement ; services effectifs après recrutement |
| T-INT-03 | Canicule (§6.2) | Demande d'électricité + 15 % ; consultations en hausse chez les vulnérables ; crise déclarable ; retour à la normale |
| T-INT-04 | Nouvelle ligne (§6.3) | Part modale bus en hausse sur les paires desservies ; aucun choix « bus » sans liaison |
| T-INT-05 | Politique de logement (§6.4) | Seuls des ménages éligibles relogés ; dépense égale au coût engagé ; résultat mesuré publié |
| T-INT-06 | Sauvegarde au milieu d'une chaîne | Sauvegarde à J+1 de la fermeture, rechargement : état identique après 30 jours à une partie non interrompue |
| T-INT-07 | Stabilité | 360 jours sans intervention : pas d'oscillation de période < 10 jours, pas d'effondrement non expliqué par les événements |
| T-INT-08 | Traçabilité | Chaque `depart` pour chômage remonte, par `cause`, à un `licenciement` |
| T-INT-09 | Déterminisme | Même graine, même suite d'actions : mêmes événements, jour par jour |
| T-INT-10 | Ordre de livraison | Un événement publié à la priorité 40 est vu le jour même par 45 et le lendemain par 20 |

---

## 11. Points de décision

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P6-D1** | Chômage de longue durée (M1) | A : départ selon les années de vie (5.1), droits selon les mois (5.4), plafonnés ; B : départ seulement après la fin des droits | **A** : garde l'effet visible pendant une partie ; le plafond évite les vagues de départs |
| **P6-D2** | Règle de livraison des événements (§1.3) | A : même jour pour les priorités supérieures, lendemain sinon ; B : tout au lendemain | **A** : plus réactif, reste déterministe |

**Décidé le 10 décembre 2026 : P6-D1 option A, P6-D2 option A (recommandations retenues). Phase validée le 10 décembre 2026.**
