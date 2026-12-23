# CITÉ — 02 · Matrice de couverture fonctionnelle (Phase 2)

| | |
|---|---|
| Date | 9 décembre 2026 |
| Statut | **À valider par le propriétaire** |
| Référence technique | `CITE-gestion-etat.zip`, révision 17 (validée en phase 1) |
| Référence fonctionnelle | Cahier des charges v1.0, §2 à §10, et prompt maître V3, §4 |
| Livrables utilisés | `01_AUDIT_TECHNIQUE.md` (validé) ; décisions D1 à D4 (`ETAT_CONTINUITE.md`) |
| Méthode | Lecture du code et exécution des tests existants sur une copie isolée (décision D4). Résultats au §10. |

## Statuts
- **EXISTANT** : présent dans le code **et** exercé par un test exécuté avec succès dans cette phase.
- **PARTIEL** : présent mais incomplet par rapport à l'exigence.
- **ABSENT** : non implémenté.
- **À CORRIGER** : présent mais incohérent ou incorrect.
- **À REFACTORER** : la fonction existe, mais sa structure empêche l'exigence (identifiants, sources de vérité, couplage).
- **NON VÉRIFIÉ** : présent dans le code, aucun test exécuté ne le couvre.

## Priorités
- **P0** : bloquant pour les fondations (lots L1 à L4 du cahier des charges, décisions D2 et D3).
- **P1** : fondamental.
- **P2** : important.
- **P3** : amélioration.

La colonne « Test » renvoie aux scripts de `outils/tests/` exécutés dans cette phase (§10). « — » signifie qu'aucun test ne couvre la ligne.

---

## 0. Socle commun (cahier des charges §0–§1)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. |
|---|---|---|---|---|---|---|
| COM-01 | Identifiants stables (citoyen, ménage, bâtiment, entreprise) | À REFACTORER | `game_scene._load` (`game_scene.gd:832`) réattribue les ids ; `households.remove` réutilise les indices (échange avec le dernier) ; `citizens._remove_agent` idem | Ids non persistants ; ménages et agents adressés par indice mouvant | Ids persistants et compteurs sauvegardés ; table de correspondance pour migrer | P0 |
| COM-02 | Une source de vérité par donnée | À REFACTORER | Population : `_residents` (`city_data.gd:899`) contre agents (`citizens.count`) contre `_pop` ; état des bâtiments : `bad` contre `hp` | Cf. A1 et A3 de l'audit ; décisions D2 et D3 | Appliquer D2 et D3 | P0 |
| COM-03 | Pas de temps simulé indépendant du rendu | PARTIEL | `game_scene._process` : `sim_dt = dt × _sim_speed`, dt plafonné à 0,1 s ; jour = 120 s (`DAY_LENGTH`) | Effets urbains cadencés en secondes **réelles** (`_effects_acc += dt`) ; statistiques toutes les 0,5 s réelles | Contexte de temps commun (heure, jour, semaine, mois, année) | P1 |
| COM-04 | Cadences heure / jour / semaine / mois / année | PARTIEL | `_end_of_day`, `_end_of_month`, `events.weekly_summary` (tous les 7 j) | Aucune cadence annuelle ; aucune cadence horaire formalisée (la journée des agents utilise `hour`) | Ajouter la cadence annuelle (vieillissement, bilans) | P1 |
| COM-05 | Bus d'événements typés, datés, idempotents | ABSENT | `events.post` (`events.gd:74`) = journal ; signal `posted` sans abonné | Les conséquences passent par recalcul | File d'événements de simulation distincte du journal | P1 |
| COM-06 | Contrat commun des systèmes (initialize, tick, save, load, validate) | PARTIEL | `setup(g)`, `reset()`, `on_day()`, `save_data()`, `load_data()` présents dans la plupart des modules | Pas de `validate_state` ; signatures hétérogènes ; accès direct à `game` | Normaliser progressivement (adaptateurs) | P2 |
| COM-07 | Sauvegarde versionnée, validation avant mutation | EXISTANT | `SAVE_VERSION 10` ; `_save_problem` (`game_scene.gd:803`) | Écriture non atomique (A8) ; migrations implicites (valeurs par défaut) | Écriture atomique ; migrations explicites par version | P1 |
| COM-08 | Threads : instantanés en lecture seule, propriétaire unique | PARTIEL | `city_sim` (tampons `_pending_*`) | Lecture hors synchronisation dans `dispatch._new_accident` (A9) | Corriger l'accès | P1 |

## 1. Démographie et population (cahier des charges §2, prompt §4.1)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| DEM-01 | Citoyen individuel avec identifiant | À REFACTORER | `citizens.gd` (tableaux `_home`, `_age`, `_job`… indexés) | Indice non stable (cf. COM-01) | Id persistant | P0 | test_menages |
| DEM-02 | Âge ou date de naissance | À REFACTORER | `_age` : 0 enfant, 1 actif, 2 senior (`citizens.gd:66`) | 3 tranches figées | Âge en années ou date de naissance | P0 | — |
| DEM-03 | Naissances | ABSENT | — | — | Transition rattachée à un ménage | P0 | — |
| DEM-04 | Décès | ABSENT | — (décision antérieure « pas de décès » limitée aux secours) | — | Mortalité par âge (à confirmer avec la décision « pas de décès dans les secours ») | P0 | — |
| DEM-05 | Vieillissement, passages enfant → actif → retraité | ABSENT | — | — | Cadence annuelle | P0 | — |
| DEM-06 | Espérance de vie simulée | ABSENT | — | — | Dépend de DEM-04 | P2 | — |
| DEM-07 | Composition des ménages | EXISTANT | `households.PROFILES`, `pick_comp`, `add` (`households.gd:17, 81, 86`) | Composition tirée à la création, figée ensuite | Faire évoluer avec DEM-03 à DEM-05 | P1 | test_menages |
| DEM-08 | Formation des familles, couples | ABSENT | — | — | Règles de mise en couple et de création de ménage | P1 | — |
| DEM-09 | Séparation, départ des enfants, recomposition | ABSENT | — | — | Scission de ménage avec recherche de logement | P1 | — |
| DEM-10 | Immigration rattachée à un ménage et un logement | À REFACTORER | Flux agrégé `inflow` (`city_life.gd:343`) ; les agents suivent `_residents` (`citizens._process_inner`) | Arrivées sans décision de ménage (D3) | Arrivées = ménages qui trouvent un logement libre | P0 | test_menages |
| DEM-11 | Émigration | PARTIEL | `consider_move` → 2 = départ (`citizens.gd:347`) ; flux `outflow` agrégé (`city_life.gd:344`) | Deux mécanismes parallèles | Ne garder que la décision des ménages (D3) | P0 | test_phase2 |
| DEM-12 | Mobilité résidentielle | EXISTANT | `_daily_moves` (1/30 des ménages par jour), `consider_move`, `_find_home`, `_move_household` | Critère principal : taux d'effort | Ajouter distance au travail, qualité, services | P1 | test_phase2 |
| DEM-13 | Population active (étudiant, occupé, chômeur, inactif, retraité) | PARTIEL | `_age` + `_job` ; profil « Étudiant » au niveau du ménage | Pas d'inactif, pas d'étudiant individuel | Statut d'activité individuel | P1 | test_menages |
| DEM-14 | Habitants agrégés au-delà du plafond | À REFACTORER | Groupes (`grp_total`, `_recompute_groups`, `citizens.gd:527`) = nombre anonyme | D3 : ménages pondérés | Ménages-types avec poids | P0 | test_menages |
| DEM-15 | Agrégats démographiques (âge, natalité, mortalité, solde, taille des ménages) | PARTIEL | Gestion (population par profil, arrivées et départs) | Pas de pyramide, de natalité ni de mortalité | Après DEM-03 à DEM-05 | P2 | — |

## 2. Économie et emploi (cahier des charges §3, prompt §4.2)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| ECO-01 | Entreprise avec identité stable | À REFACTORER | Données dans le dictionnaire du bâtiment (`et`, `ea`, `ec`) ; `economy.ensure` (`economy.gd:109`) | L'entreprise *est* le bâtiment ; pas d'id propre | Entité entreprise rattachée à un local | P1 | test_phase2 |
| ECO-02 | Types d'activité, secteurs | EXISTANT | `economy.TYPES`, `TECH_TYPE` | — | — | — | test_phase2 |
| ECO-03 | Création d'entreprises | PARTIEL | Création automatique avec chaque bâtiment d'emploi (`ensure`) | Pas de décision d'ouvrir selon la demande | Ouverture selon la demande locale | P2 | test_phase2 |
| ECO-04 | Fermeture, faillite | À CORRIGER | `economy.bankrupt` (`economy.gd:228`) : repreneur immédiat + `_degrade` | Pas de local vacant ni de délai (A5) ; la fermeture n'est pas un événement consommé | Fermeture réelle, local vacant, délai de reprise | P1 | test_phase2 |
| ECO-05 | Production, chiffre d'affaires | PARTIEL | `economy.accounts` (`economy.gd:131`) : chiffre d'affaires = employés × `PROD` × demande | Pas de stocks ni de production physique | Stocks et production (cahier des charges §3) | P2 | test_phase2 |
| ECO-06 | Postes : un poste, un titulaire | À REFACTORER | Postes = capacité × activité (`_posts`) ; embauche selon une cible globale `jobs_target` (`citizens.gd:577-620`) | Postes non identifiés (A4) | Entité poste ; appariement poste ↔ citoyen | P0 | test_phase3 |
| ECO-07 | Recrutement selon qualification et trajet | PARTIEL | Choix des chômeurs au trajet le plus court parmi 4 tirages ; `_assign` | Pas de qualification | Compétences et métiers | P1 | test_phase3 |
| ECO-08 | Licenciements | PARTIEL | Excédent de la cible (`citizens.gd:612-620`) ; `_check_work` (`citizens.gd:1033`) | Non rattachés à une décision de l'entreprise | Licenciement émis par l'entreprise | P1 | test_phase3 |
| ECO-09 | Chômage, taux et par quartier | EXISTANT | `_unemployment`, `_q_unemp` (`city_data.gd:852`) | — | — | — | test_phase45 |
| ECO-10 | Salaires | À CORRIGER | Ménage : `PROFILES[p].wage` (`households.gd:193`) ; entreprise : `economy.WAGE` (`economy.gd:26`) | **Deux salaires indépendants** : le salaire payé par l'entreprise n'est pas celui reçu par le salarié | Salaire porté par le poste | P0 | — |
| ECO-11 | Revenus des ménages | EXISTANT | `households.compute` (`households.gd:183`) | Dépend d'ECO-10 | — | — | test_menages |
| ECO-12 | Dépenses (alimentation, énergie, transport, santé, loisirs) | ABSENT | Seul le loyer est déduit (taux d'effort) | — | Budget du ménage complet | P1 | — |
| ECO-13 | Épargne, endettement, impayés | ABSENT | — | — | Solde du ménage persistant | P1 | — |
| ECO-14 | Consommation reliée aux commerces | PARTIEL | Demande commerciale ← revenu médian (`economy.gd:18-35`, sensibilité) | Pas de flux de dépense ménage → commerce | Après ECO-12 | P2 | test_phase2 |
| ECO-15 | Rentabilité, trésorerie des entreprises | EXISTANT | `ec` (trésorerie), `CASH_FAIL` | — | — | — | test_phase2 |
| ECO-16 | Prix et concurrence | ABSENT | — | — | Avec amortisseurs (cahier des charges §3) | P3 | — |
| ECO-17 | Fiscalité des entreprises | EXISTANT | `_business_tax` (`city_life.gd:166`), `_tax` par zone | — | — | — | test_phase2 |
| ECO-18 | Commerce extérieur, marchandises | PARTIEL | `_goods`, `_food`, `_trade_net` agrégés (`city_life.gd:71, 64, 131`) ; camions de livraison visuels (`fleet.deliveries`) | Agrégé ; livraisons non reliées aux stocks | Flux de marchandises reliés aux stocks | P3 | test_phase3b |

## 3. Logement et conditions de vie (cahier des charges §4, prompt §4.3)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| LOG-01 | Unités de logement distinctes du bâtiment | ABSENT | Capacité = étages × cases × 6 (`citizens._capacity`, `citizens.gd:225`) | Immeuble = un bloc de places | Unités (appartements) avec capacité et loyer | P0 | — |
| LOG-02 | Offre, demande résidentielle | PARTIEL | `_demand[Z_RES]`, `_housing` | Demande agrégée, pas issue des ménages | Demande = ménages en recherche | P1 | test_run |
| LOG-03 | Loyers | EXISTANT | `households.rent_for`, `RENT_BASE` | Loyer recalculé chaque jour (pas de bail) | — | P2 | test_phase2 |
| LOG-04 | Taux d'effort | EXISTANT | `households.effort`, `median_effort`, `EFFORT_*` | — | — | — | test_phase2 |
| LOG-05 | Vacance | PARTIEL | « Logements occupés % » (`game_scene.gd:1356`) | Pas de statut vacant par logement (D2) | Statut d'occupation (D2) | P0 | — |
| LOG-06 | Surpeuplement | ABSENT | — | — | Après LOG-01 | P1 | — |
| LOG-07 | Insalubrité, dégradation | À REFACTORER | `bad` (`_degrade`) et `hp`/`soot` (`_daily_wear`) | Doublon (A3), décision D2 | Appliquer D2 | P0 | test_etat (PV) |
| LOG-08 | Logement social | EXISTANT | `b.soc`, `SOCIAL_RENT`, `social_subsidy` | — | — | — | test_phase2 |
| LOG-09 | Aides au logement | ABSENT | Aucune aide individuelle (seul le loyer social) | — | Programme d'aide (lien SER-10) | P1 | — |
| LOG-10 | Relogement, expulsions | EXISTANT | `citizens.evict` (`citizens.gd:189`), événement `expulsion` | — | — | — | test_phase2 |
| LOG-11 | Sans-abrisme | À REFACTORER | `_homeless` flottant, formule sur le chômage (`city_life.gd:542-557`) ; foyers `S_SHELTER`, soupe `S_SOUP` | Non issu des ménages expulsés (seulement `n × 0,5`) | États de précarité des ménages (cahier des charges §4) | P1 | test_run |
| LOG-12 | Valeur foncière | EXISTANT | `_land` (`_fx_land`) | — | — | — | test_phase45 |
| LOG-13 | Choix du logement (prix, qualité, distance, écoles, sécurité) | PARTIEL | `_find_home(n, p, exclude, max_rent)` (`citizens.gd:269`) | Critères : taille et prix | Pondération multicritère | P1 | test_phase2 |

## 4. Services publics et protection sociale (cahier des charges §5, prompt §4.4)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| SER-01 | Éducation : affectation des enfants dans la limite des places | EXISTANT | `_assign` (école), `_school_ids`, `SVC_CAPACITY[13]` | Pas de niveau scolaire | — | P2 | test_phase3 |
| SER-02 | Santé : besoins, prévention, hospitalisation | PARTIEL | `b.sick` (formule par bâtiment, `_fx_sat`) ; malaises → ambulance (`dispatch`) | Maladie par bâtiment, pas par individu ; pas de consultation | Santé abstraite individuelle | P1 | test_phase45 |
| SER-03 | Police, sécurité | EXISTANT | Couverture, `_crime`, `_q_crime`, patrouilles, cambriolages | — | — | — | test_phase45 |
| SER-04 | Pompiers, incendies | EXISTANT | `dispatch` (T_FIRE), `_burn`, `_fire_destroy` | — | — | — | test_phase45 |
| SER-05 | Temps d'intervention | EXISTANT | `dispatch` : délais mesurés, `FIRE_SAVE`, `MED_*` | — | — | — | test_phase45 |
| SER-06 | Capacité, saturation | EXISTANT | `SVC_CAPACITY` × niveau × budget ; `b.load`, efficacité (`city_life.gd:977-981`) ; alertes de saturation (`city_life.gd:1597`) | Saturation réduit la couverture, pas de file d'attente | Délais d'attente | P2 | test_phase45 |
| SER-07 | Accessibilité, couverture territoriale | PARTIEL | `_stamp` en disque autour du bâtiment (distance à vol d'oiseau) | Pas de distance réseau pour les couvertures | Accès par le réseau (routes.gd) | P2 | — |
| SER-08 | Qualité de service | PARTIEL | Niveau de service (`_svc_lv`), budget % | Pas d'effectifs | Personnel et qualité | P2 | — |
| SER-09 | Coûts de fonctionnement | EXISTANT | `SVC[kind].upkeep` × niveau × budget (`_monthly_flows`) | — | — | — | test_run |
| SER-10 | Protection sociale : aides avec éligibilité, montant, budget | À CORRIGER | `AID_UNEMP`, `AID_CHILD`, `AID_MIN` (`households.gd:26-28`) | **Versées au ménage mais jamais payées par la ville** (aucune occurrence hors `households.gd`) | Ledger des aides imputé au budget | P0 | — |
| SER-11 | Services sociaux (foyers, soupe populaire) | PARTIEL | `S_SHELTER`, `S_SOUP` ; `_street` | Agrégé (lien LOG-11) | — | P2 | test_run |
| SER-12 | Services essentiels : eau, énergie, assainissement, déchets | EXISTANT | `_fx_networks` ; décharges, épuration, bennes (phase 5) | Pas de pannes | Pannes, saturation (cahier des charges §5) | P2 | test_phase45 |

## 5. Mobilité et transports (cahier des charges §6, prompt §4.5)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| MOB-01 | Domicile-travail | EXISTANT | `citizens._step_agent`, `_emit` (P_WORK) | — | — | — | test_phase3 |
| MOB-02 | Scolaire | EXISTANT | P_SCHOOL | — | — | — | test_phase3 |
| MOB-03 | Achats | EXISTANT | P_SHOP, `_pick_fun` | — | — | — | test_phase3 |
| MOB-04 | Loisirs | EXISTANT | P_LEISURE | — | — | — | test_phase3 |
| MOB-05 | Déplacements médicaux | ABSENT | Aucun motif santé | — | Motif P_HEALTH relié à SER-02 | P2 | — |
| MOB-06 | Choix modal selon temps, coût, confort | À REFACTORER | `_pick_mode` (`citizens.gd:412`) : **tirages aléatoires** pondérés par la distance et l'existence d'une ligne | Ni coût, ni temps comparé, ni possession de voiture | Choix modal par utilité ; voiture du ménage | P1 | test_phase3b |
| MOB-07 | Transports individuels (voiture, deux-roues, taxi, marche) | EXISTANT | Modes FOOT, CAR, BUS, BIKE, TAXI | — | — | — | test_phase3b |
| MOB-08 | Transport collectif (lignes, arrêts, capacité, voyageurs) | EXISTANT | `fleet.gd` : lignes, `_queue`, montées | Pas de tarif ni de fréquence réglable | Tarif, fréquence | P2 | test_phase3b |
| MOB-09 | Marchandises, logistique | PARTIEL | Camions de livraison (`fleet`), bennes | Non reliés aux stocks (ECO-05) | Avec ECO-05 | P3 | test_phase45 |
| MOB-10 | Circulation, congestion | EXISTANT | `city_sim` : `stat_avg_speed`, `stat_stopped` | — | — | — | test_phase3 |
| MOB-11 | Temps de déplacement | EXISTANT | `_cmin`, `home_commute`, `_minutes_to` | — | — | — | test_phase3 |
| MOB-12 | Accessibilité équitable (sans voiture, âgés) | ABSENT | — | — | Indicateur d'accès | P2 | — |
| MOB-13 | Fréquentation | EXISTANT | `trips_last`, montées bus | — | — | — | test_phase3b |
| MOB-14 | Coût des déplacements | ABSENT | — | — | Avec ECO-12 | P2 | — |
| MOB-15 | Pollution due aux transports | ABSENT | Routes : bruit seulement (`_stamp(1…)`), aucune émission d'air | — | Émissions selon le trafic | P2 | — |
| MOB-16 | Stationnement | EXISTANT | `_park_n`, parkings, recherche | — | — | — | test_phase3 |
| MOB-17 | Accidents | EXISTANT | `dispatch._new_accident` | Lecture non synchronisée (A9) | Corriger | P1 | test_phase45 |

## 6. Vie sociale et comportements (cahier des charges §7, prompt §4.6)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| SOC-01 | Loisirs (équipements, sorties) | PARTIEL | `LEISURE` (parcs, places, stade…), sorties du week-end | Pas de choix selon les préférences | — | P2 | test_phase3 |
| SOC-02 | Culture | ABSENT | — | — | Équipements culturels | P3 | — |
| SOC-03 | Relations familiales | PARTIEL | Appartenance au ménage seulement | — | Liens explicites | P2 | — |
| SOC-04 | Relations sociales (amis, voisins, collègues) | ABSENT | — | — | Relations plafonnées | P2 | — |
| SOC-05 | Vie associative, participation | ABSENT | — | — | — | P3 | — |
| SOC-06 | Satisfaction | À REFACTORER | Score unique `b.sat` (`city_life.gd:1300`), `_avg_sat` | Le cahier des charges demande des dimensions séparées | Satisfaction multidimensionnelle | P1 | test_run |
| SOC-07 | Isolement | ABSENT | — | — | Après SOC-04 | P3 | — |
| SOC-08 | Cohésion, tensions, plaintes | ABSENT | (`_mood` = humeur des décisions, cf. GOV-07) | — | — | P3 | — |
| SOC-09 | Événements collectifs | ABSENT | Journal seulement | — | — | P3 | — |
| SOC-10 | Préférences légères | ABSENT | — | — | — | P2 | — |

## 7. Environnement et santé publique (cahier des charges §8, prompt §4.7)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| ENV-01 | Qualité de l'air | PARTIEL | `_pollution` : industrie, centrale, décharge, incinérateur, épuration (`city_life.gd:987-996`) | Pas de trafic (MOB-15), pas de vent | Sources et diffusion | P2 | test_phase45 |
| ENV-02 | Pollution de l'eau | ABSENT | Eaux usées raccordées ou non (malus), sans pollution d'eau | — | — | P3 | — |
| ENV-03 | Bruit | EXISTANT | `_noise` (routes, industrie, stade) | Pas d'écran bâti | — | P3 | test_phase45 |
| ENV-04 | Déchets | EXISTANT | Phase 5 (collecte, capacité, bennes) | — | — | — | test_phase45 |
| ENV-05 | Espaces verts | PARTIEL | Couverture d'agrément (slot 4), arbres d'avenue (`_stamp(6…)`) | Pas d'effet sur l'air ni la chaleur | — | P2 | — |
| ENV-06 | Météo dans la simulation | ABSENT | `weather.gd` purement visuel (A7) | — | Séparer l'état météo de simulation de l'affichage | P2 | — |
| ENV-07 | Température, canicule, épisodes extrêmes | ABSENT | — | — | Après ENV-06 | P2 | — |
| ENV-08 | Exposition et effets sanitaires | PARTIEL | `sick = 0,3 − 0,35 × couverture + 0,6 × pollution + insalubrité` (`city_life.gd:1291`) | Par bâtiment | Par ménage ou individu (SER-02) | P2 | test_phase45 |
| ENV-09 | Qualité environnementale par quartier | PARTIEL | Quartiers 8 × 8 (`Q_SIZE`) pour le chômage et la criminalité seulement | Pas d'indicateur environnemental par quartier | — | P3 | — |
| ENV-10 | Risques (inondation, sécheresse) | ABSENT | Incendie seulement | — | — | P3 | — |

## 8. Gouvernance et politique municipale (cahier des charges §9, prompt §4.8)

| ID | Exigence | État | Fichiers / fonctions | Limitations | Intervention | Prio. | Test |
|---|---|---|---|---|---|---|---|
| GOV-01 | Budget (recettes, dépenses) | EXISTANT | `_monthly_flows` (`city_life.gd:103`), Gestion | Calcul global ; pas de journal des écritures | Ledger traçable | P1 | test_run |
| GOV-02 | Fiscalité | EXISTANT | `_tax` par zone (0 à 9) | Pas d'effet comportemental différé | — | P2 | test_run |
| GOV-03 | Dette | EXISTANT | `_loans` (`LOAN_AMOUNT`, `LOAN_MAX`, 24 mois) ; cessation de paiements | — | — | — | test_run |
| GOV-04 | Investissements | PARTIEL | Coûts de construction payés immédiatement (`_pay`) | Pas de délai d'exécution budgétaire | — | P2 | — |
| GOV-05 | Dépenses publiques par poste | EXISTANT | `_budget[kind]` (%), éclairage `B_LIGHT` | — | — | — | test_phase45 |
| GOV-06 | Politiques municipales paramétrables (coût, cible, durée) | PARTIEL | Dilemmes et contrats (`missions.gd`, `_contracts`) | Choix ponctuels, non paramétrables | Politiques sous forme de données | P2 | test_run |
| GOV-07 | Satisfaction politique | PARTIEL | `_mood` (s'estompe de 25 % par mois) | Pas par groupe ni par quartier | — | P2 | — |
| GOV-08 | Élections | ABSENT | — | — | — | P3 | — |
| GOV-09 | Administration (effectifs, délais) | ABSENT | — | — | — | P3 | — |
| GOV-10 | Participation, contestation | ABSENT | — | — | — | P3 | — |
| GOV-11 | Gestion de crise | ABSENT | — | — | — | P3 | — |
| GOV-12 | Subventions, dotations | EXISTANT | `_subsidy` (dotation des petites villes), contrats | — | — | — | test_run |

## 9. Scénarios transversaux (cahier des charges §10)

| ID | Scénario | État | Constat |
|---|---|---|---|
| X-01 | Fermeture d'entreprise | PARTIEL | Chaîne obtenue par recalcul (audit §6.5) ; repreneur immédiat (ECO-04) ; salaire du ménage indépendant de l'entreprise (ECO-10) ; aides non imputées à la ville (SER-10) |
| X-02 | Nouveau quartier | PARTIEL | Construction, capacité et services présents ; arrivées par flux agrégé (DEM-10) |
| X-03 | Canicule | ABSENT | ENV-06 et ENV-07 |
| X-04 | Nouvelle ligne de transport | PARTIEL | La ligne existe et des voyageurs montent ; le choix modal est aléatoire (MOB-06) |
| X-05 | Politique de logement | PARTIEL | Logement social présent ; pas d'aides individuelles (LOG-09) |

---

## 10. Tests exécutés (décision D4)

Copie isolée de l'archive de la révision 17 (SHA-256 65006cbc…d9b1d), Godot 4.7.2, import préalable. Aucun fichier source modifié. Journaux complets : dossier de travail `logs_p2/`.

### 10.1 Campagne sans affichage (`--headless`)

| Test | Sortie | Durée | Résultat lu dans le journal |
|---|---|---|---|
| test_compat | 0 | 6 s | Chargement de l'emplacement 3 réussi (40 bâtiments, 112 routes) |
| test_etat | 0 | 12 s | 11 / 11, « TEST ETAT RÉUSSI » |
| test_menages | 0 | 23 s | 20 réussis, 0 échec (rechargement : mêmes habitants, ménages, profils, âges, emplois) |
| test_phase2 | 0 | 17 s | 18 réussis, 0 échec |
| test_phase3 | 0 | 51 s | 19 réussis, 0 échec |
| test_phase3b | 0 | 50 s | 26 réussis, 0 échec |
| test_phase45 | 0 | 50 s | 29 réussis, 0 échec |
| test_run | 0 | 157 s | Partie complète jusqu'à « TEST FIN », reconstruction de tous les blocs OK (pas de compteur réussis/échecs dans ce test) |
| test_audit | 0 | 47 s | Mesures relevées (ex. `_end_of_day` 12,5 ms, Gestion `_refresh` 26,0 ms, 169 véhicules, 204 Mo, 2 736 nœuds) ; pas de verdict |
| test_input | 1 | 16 s | 23 réussis, 15 échecs : **conditions d'essai**, la fenêtre sans affichage mesure 64 × 64 au lieu de 1920 × 1080 ; repris en fenêtre : 38 / 38 (voir 10.2) |
| test_ui_rapide | 0 | 5 s | 3 captures impossibles (`save_png` sur image nulle : pas de rendu sans affichage) ; **non concluant** |
| test_ui | 0 | 23 s | Audit des boutons : 261 boutons, 0 sans action. 25 captures impossibles (même cause) ; **captures non vérifiées** |

### 10.2 Reprise de test_input en fenêtre virtuelle 1920 × 1080 (Xvfb, pilote opengl3)

- Premier passage (interrompu par le propriétaire) : **30 essais sur 38 exécutés, 30 réussis** — dont les 13 essais souris et clavier échoués en 64 × 64 (molette, cliquer-glisser route et zone, aperçu au survol, pose du service, fiche, glissés souris, double clic, F3, reprise après pause, G).
- Second passage, limité aux 8 essais restants (copie du test hors projet, sans capture, 79 s) : **8 réussis, 0 échec, exécutés** (J ouvre le journal ; V change de vue ; Échap ouvre la pause ; raccourcis bloqués pendant la pause ; Échap ferme la pause ; Flânerie : marcher 0,80 m, regarder, quitter).
- Bilan : **38 essais sur 38 réussis en 1920 × 1080**, en deux passages. Les 15 échecs de la campagne sans affichage tenaient à la taille de fenêtre.

### 10.3 Non exécuté

- Captures de test_ui (25) et test_ui_rapide (3) : non vérifiées ; elles demandent un rendu réel. Rendu Forward+ sur processeur (lavapipe) instable à la révision 16 (A14).
- Aucune mesure sur la carte graphique du propriétaire (GTX 1050 Ti).

### 10.4 Effet sur les statuts

Tous les tests cités dans la colonne « Test » des lignes EXISTANT ont réussi : aucun statut n'est rétrogradé. Les échecs de test_input et les captures manquantes relèvent de l'environnement d'essai et ne touchent aucune exigence de simulation.

## 11. Synthèse

**115 exigences** (sections 0 à 8) et **5 scénarios transversaux**.

| Statut | Exigences | Scénarios |
|---|---|---|
| EXISTANT | 38 | 0 |
| PARTIEL | 30 | 4 |
| ABSENT | 32 | 1 |
| À REFACTORER | 12 | 0 |
| À CORRIGER | 3 | 0 |
| NON VÉRIFIÉ | 0 | 0 |

Priorités des exigences : **P0 16**, P1 26, P2 31, P3 16 ; 26 lignes EXISTANT sans intervention (« — »).

Par dimension : la mobilité (11 / 17 EXISTANT) et les services publics (7 / 12) sont les plus avancés ; la vie sociale (7 / 10 ABSENT), la démographie (6 / 15 ABSENT) et l'environnement (4 / 10 ABSENT) les moins couverts.

**Les 16 P0** forment le socle à traiter en premier :
- Identité et source unique : COM-01 (ids stables), COM-02 (une source de vérité), DEM-01, DEM-14 (agrégation au-delà du plafond) — décision D3.
- Cycle de vie : DEM-02 (âge), DEM-03 (naissances), DEM-04 (décès), DEM-05 (vieillissement), DEM-10 (arrivées rattachées à un ménage et un logement), DEM-11 (départs).
- Emploi et revenus : ECO-06 (un poste, un titulaire), ECO-10 (salaire du ménage ≠ salaire payé par l'entreprise).
- Logement : LOG-01 (unités de logement), LOG-05 (vacance), LOG-07 (dégradation : `bad` contre `hp`) — décision D2.
- Protection sociale : SER-10 (aides non imputées au budget de la ville).

Les trois **À CORRIGER** (ECO-04 reprise immédiate après faillite, ECO-10, SER-10) sont des incohérences comptables ou de règles, corrigeables sans refonte. Les douze **À REFACTORER** dépendent presque tous des identifiants stables et de la source unique de population : ils fixent l'ordre des travaux pour la cartographie des dépendances (phase 3).
