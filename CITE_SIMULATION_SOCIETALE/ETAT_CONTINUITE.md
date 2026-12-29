# CITÉ — État de continuité (simulation sociétale)

Mis à jour le 15 décembre 2026 (dossier validé ; lot L0 terminé avec réserves ; I-01-01 validée ; I-01-02 validée ; I-01-03 validée ; I-01-04 validée ; I-01-07 validée ; `test_phase3b` : graine fixée et montée dans le bus vérifiée dans des conditions maîtrisées, 7/7 ; modification validée le 11 déc. ; I-01-05 validée ; I-01-06 validée ; `test_phase45` corrigé (option A), validé le 12 déc. ; I-01-08 validée le 12 déc. avec D-1 A et D-2 A, tests adaptés ; I-01-09 validée le 12 déc. (D-3 A, D-4 A, D-5 A, D-6 A) ; I-01-10 validée le 12 déc. ; I-01-11 validée le 12 déc. avec D-7 A ; lot L1 terminé et validé le 12 déc., archive `CITE-L1.zip` ; I-02-01 validée le 13 déc. avec D-8 A et D-9 A ; I-02-02 validée le 13 déc. avec D-10 A, D-11 A, D-12 A et D-13 A ; I-02-03 validée le 13 déc. avec D-14 A à D-22 A ; I-02-04 validée le 13 déc. avec D-23 A à D-32 A ; I-02-04b (chargement déterministe) validée le 13 déc. avec D-33 A à D-39 A ; I-02-04c (démographie en 4 tranches, D-31/D-32) validée le 13 déc. avec D-40 A à D-44 A ; I-02-05 : audit validé le 15 déc. avec D-45 A à D-51 A, réalisation faite et testée ; « ○ » reçu le 15 déc., puis « ● » : D-52 A à D-54 A, puis D-55 A ; I-02-05 validée ; **lot L2 terminé et validé le 15 déc.**, étiquettes `I-02-05` et `L2`, archive `CITE-L2.zip`).

## Références
- **Code** : `CITE-gestion-etat.zip`, révision 17, SHA-256 `65006cbc…d9b1d`, format de sauvegarde 10.
- **Fonctionnel** : `CITE_Cahier_des_charges_simulation_societale_v1.docx` (v1.0).
- **Pilotage** : prompt maître CITÉ V3. Une étape à la fois, avec validation explicite ; aucune modification du code pendant l'audit et la conception.
- **Raccourcis du propriétaire** (fixés le 15 déc.) : « >> » = « Quelle étape suit dans le lot en cours ? » ; « ○ » = « je valide l'intervention » (sans choix d'options : s'il reste des décisions ouvertes, demander lesquelles) ; « ● » = « je valide l'intervention avec tes recommandations ». Réponses en français uniquement.

## Étapes
| Phase | Livrable | État |
|---|---|---|
| 1 — Audit technique | `01_AUDIT_TECHNIQUE.md` | **VALIDÉ le 9 déc. 2026** |
| 2 — Matrice de couverture | `02_MATRICE_COUVERTURE.md` | **VALIDÉ le 9 déc. 2026** |
| 3 — Cartographie des dépendances | `03_CARTOGRAPHIE_DEPENDANCES.md` | **VALIDÉ le 9 déc. 2026** |
| 4 — Architecture cible | `04_ARCHITECTURE_CIBLE.md` | **VALIDÉ le 9 déc. 2026** |
| 5.1 — Démographie | `05_01_DEMOGRAPHIE.md` | **VALIDÉ le 9 déc. 2026** |
| 5.2 — Économie et emploi | `05_02_ECONOMIE_EMPLOI.md` | **VALIDÉ le 9 déc. 2026** |
| 5.3 — Logement | `05_03_LOGEMENT.md` | **VALIDÉ le 10 déc. 2026** |
| 5.4 — Services publics | `05_04_SERVICES_PUBLICS.md` | **VALIDÉ le 10 déc. 2026** |
| 5.5 — Mobilité | `05_05_MOBILITE.md` | **VALIDÉ le 10 déc. 2026** |
| 5.6 — Vie sociale | `05_06_VIE_SOCIALE.md` | **VALIDÉ le 10 déc. 2026** |
| 5.7 — Environnement | `05_07_ENVIRONNEMENT.md` | **VALIDÉ le 10 déc. 2026** |
| 5.8 — Gouvernance | `05_08_GOUVERNANCE.md` | **VALIDÉ le 10 déc. 2026** |
| 6 — Matrice d'interactions | `06_MATRICE_INTERACTIONS.md` | **VALIDÉ le 10 déc. 2026** |
| 7 — Sauvegardes et performances | `07_01_SAUVEGARDES_MIGRATIONS.md`, `07_02_PERFORMANCES.md` | **VALIDÉ le 10 déc. 2026** |
| 8 — Plan de tests | `08_PLAN_DE_TESTS.md` | **VALIDÉ le 10 déc. 2026** |
| 9 — Feuille de route | `09_FEUILLE_DE_ROUTE.md` | **VALIDÉ le 10 déc. 2026 (validation finale)** |

## Décisions validées
- **D1 (9 déc.)** : NON, GitHub n'est pas mis à jour ; la référence reste l'archive de la révision 17.
- **D4 (9 déc.)** : OUI, les tests existants pourront être exécutés pendant la phase 2, sans modifier le code.
- **D2 (9 déc.)** : état physique et occupation séparés. `hp` (0–100) est la seule source de l'état physique ; un statut d'occupation (occupé, vacant, abandonné, condamné) change pour des causes identifiées ; `bad` devient une donnée dérivée, puis il est retiré avec une migration des anciennes sauvegardes.
- **D3 (9 déc.)** : les ménages d'abord. Arrivées, départs, naissances, décès et vieillissement passent par les ménages ; les totaux sont calculés à partir d'eux et jamais écrits directement. Au-delà de 10 000 agents, on utilise des ménages pondérés (ménages-types représentant plusieurs ménages réels).
- **P4-D1 (9 déc.)** : effets urbains cadencés en temps simulé (une passe par heure simulée).
- **P4-D2 (9 déc.)** : sauvegarde v11 à sens unique ; copie `.bak` de l'ancienne ; la nouvelle version lit toujours v1 à v10.
- **P4-D3 (9 déc.)** : rattrapage plafonné à 4 jours par image ; au-delà, l'horloge ralentit.
- **P5.1-D1 (9 déc.)** : 6 min de jeu (3 jours) = 1 an démographique ; toutes les durées de population en années démographiques.
- **P5.1-D2 (9 déc.)** : décès naturels (Gompertz) et décès liés aux incidents mal secourus, plafonnés ; réglage par défaut « Réduits ».
- **P5.1-D3 (9 déc.)** : sexe des personnes ; procréation femme-homme (1) et femme-femme (0,35), pas homme-homme ; 3 % de couples de même sexe (valeur de départ).
- **P5.2-D1 à D4 (9 déc.)** : postes regroupés par (entreprise, niveau) ; 3 qualifications ; stocks et prix par secteur au niveau de la ville ; faillite = local vacant sans dégradation directe.
- **P5.3-D1 à D4 (10 déc.)** : logements par (bâtiment, type) ; entretien privé conditionné à l'occupation ≥ 50 % ; parcours de précarité complet ; logement social sous plafond de ressources.
- **P5.4-D1 (10 déc.)** : aides nationales versées hors trésorerie municipale ; programmes municipaux (aide d'urgence, logement social, foyers) payés par le grand livre à l'échelle de jeu.
- **P5.4-D2 (10 déc.)** : postes publics réels (employeur « Ville ») dans les pools de 5.2, salaires via le grand livre.
- **P5.4-D3 (10 déc.)** : couverture par distance sur le réseau routier ; parcs et monuments gardent le disque.
- **P5.4-D4 (10 déc.)** : santé individuelle abstraite et files de consultation ; `b.sick` dérivé.
- **P5.4-D5 (10 déc.)** : pannes des réseaux, réglage « Réduites » par défaut.
- **P5.5-D1 (10 déc.)** : choix modal par coût généralisé et logit ; mode habituel pour travail et école.
- **P5.5-D2 (10 déc.)** : voitures par ménage (0–2), coût par voiture.
- **P5.5-D3 (10 déc.)** : nombre de bus par ligne et tarif réglés par le joueur ; une correspondance.
- **P5.5-D4 (10 déc.)** : congestion par quartier tirée de la copie du trafic.
- **P5.5-D5 (10 déc.)** : livraisons reliées aux stocks, camion = lot.
- **P5.6-D1 (10 déc.)** : liens individuels plafonnés (6 hors famille) pour les agents, capital social agrégé au-delà.
- **P5.6-D2 (10 déc.)** : satisfaction en sept dimensions, globale recalée sur la révision 17 (± 3 points).
- **P5.6-D3 (10 déc.)** : plaintes par quartier avec résolution, puis tensions.
- **P5.6-D4 (10 déc.)** : bibliothèque, salle des fêtes, maison des associations.
- **P5.7-D1 (10 déc.)** : air persistant (dépôt, diffusion, vent, relief), calé sur la révision 17.
- **P5.7-D2 (10 déc.)** : `climate.gd` décide la météo, `weather.gd` affiche (corrige A7).
- **P5.7-D3 (10 déc.)** : canicule, inondation, sécheresse ; réglage « Réduits » par défaut.
- **P5.7-D4 (10 déc.)** : sols pollués persistants, qualité par plan d'eau, dépollution.
- **P5.8-D1 (10 déc.)** : budget en sections ; investissements de plus de 5 000 payés par tranches pendant le chantier.
- **P5.8-D2 (10 déc.)** : politiques comme données (catalogue, crochets, « Bâtiment et travaux ») ; vie politique : partis fictifs à sept axes municipaux, promesses mesurables, candidat créé par le joueur, vote selon les revendications réelles, événements politiques.
- **P5.8-D3 (10 déc.)** : opinion par groupe et quartier ; mandat de 6 années de vie (36 min).
- **P5.8-D4 (10 déc.)** : état de crise ; tutelle au lieu de l'arrêt du jeu.
- **P5.8-D5 (10 déc.)** : scrutin à deux tours.
- **P5.8-D6 (10 déc.)** : pas de fin de partie à la défaite électorale ; la liste élue donne la direction du mandat (objectifs, missions).
- **P5.8-D7 (10 déc.)** : seule condition de fin : faillite durable (12 mois sous tutelle sans redressement).
- **Modèle de temps (10 déc.)** : un jour = 120 s (inchangé) ; vrais mois de 28 à 31 jours et semaine de 7 jours ; une année de vie = 6 min = 3 jours de jeu (P5.1-D1 confirmée ; 0 à 50 ans = 5 h à × 1) ; mandat par défaut de 6 années de vie (36 min) ; date affichée sans année de calendrier ; le jeu continue fenêtre réduite ; rattrapage d'absence plafonné à 30 jours (1 jour par minute d'absence), en mode prudent, désactivable. Discussion préalable : propositions 1 s = 1 jour puis 30 s = 1 jour, écartées par le propriétaire au profit de cette combinaison.
- **P6-D1 (10 déc.)** : départ pour chômage de longue durée selon les années de vie, droits au chômage selon les mois, départs plafonnés à 2 % des ménages par an.
- **P6-D2 (10 déc.)** : un événement est livré le jour même aux systèmes de priorité supérieure, le lendemain aux autres.
- **P7-D1 (10 déc.)** : copie `ville_N.v10.json` à la première sauvegarde v11, jamais supprimée automatiquement.
- **P7-D2 (10 déc.)** : sauvegarde automatique à chaque fin de mois et à la fermeture, emplacement « Auto » en rotation, désactivable.
- **P7-D3 (10 déc.)** : générateurs aléatoires par système, états sauvegardés (rechargement strictement identique).
- **P7-D4 (10 déc.)** : avertissement au-delà de 5 % de personnes réparées au chargement, chargement toujours possible.
- **P7-D5 (10 déc.)** : étapes du jour réparties sur plusieurs images, 6 ms par image au plus, ordre conservé.
- **P7-D6 (10 déc.)** : fenêtre réduite à 20 images par seconde, rendu coupé, simulation à vitesse normale.
- **P8-D1 (10 déc.)** : tests sous la forme des tests existants (scripts `SceneTree` sans affichage), sans dépendance.
- **P8-D2 (10 déc.)** : un lot est livrable si ses tests, les 12 tests existants, les invariants et les contrôles du code passent.
- **P8-D3 (10 déc.)** : 5 graines pour les tests de simulation.
- **P9-D1 (10 déc.)** : format 11 avec L1, puis un numéro de plus par lot qui ajoute des données, chacun avec sa migration et ses tests.
- **P9-D2 (10 déc.)** : points de restauration par dépôt git local jamais publié, plus une archive zip à la fin de chaque lot.
- **P9-D3 (10 déc.)** : mode de création de carte après la version candidate (L10), avec un échange préalable sur les outils.
- **P4-D4 (9 déc.)** : `_bld` reste un dictionnaire, avec schéma documenté, accesseurs et un écrivain par clé.
- Décisions antérieures du projet, toujours en vigueur : population mixte (agents ≤ 10 000, puis ménages pondérés selon D3) ; anciennes sauvegardes toujours chargeables. (« Pas de décès dans les secours » : levée par P5.1-D2.)

## Conclusions principales de la phase 1
- Architecture en objet global : héritage en chaîne, modules qui écrivent dans `game`.
- Manques :
  - démographie dynamique ;
  - identifiants stables ;
  - postes d'emploi individualisés ;
  - bus d'événements (signal `events.posted` sans abonné) ;
  - effets de la météo sur la simulation.
- Doublons : population (`_residents` contre agents) ; état des bâtiments (`bad` contre `hp`).
- Tests et performances non à jour depuis la révision 9 ou 10.

## Conclusions principales de la phase 2
- 115 exigences : 38 EXISTANT, 30 PARTIEL, 32 ABSENT, 12 À REFACTORER, 3 À CORRIGER. Scénarios : 4 PARTIEL, 1 ABSENT.
- 16 P0 : identifiants et source unique (COM-01, COM-02, DEM-01, DEM-14), cycle de vie (DEM-02 à 05, DEM-10, DEM-11), emploi et salaires (ECO-06, ECO-10), logement (LOG-01, LOG-05, LOG-07), aides (SER-10).
- Tests (D4) : 9 tests de simulation réussis ; test_input 38 / 38 en fenêtre 1920 × 1080 (15 échecs sans affichage dus à la fenêtre de 64 × 64) ; boutons 261 / 261 avec action ; captures d'interface non vérifiées (pas de rendu sans affichage) ; carte graphique du propriétaire non mesurée.

## Conclusions principales de la phase 3
- Couplage : tous les modules lisent et écrivent `game` ; `_bld` (dictionnaire sans schéma) est lu par 9 modules.
- Écrivains multiples : `_money` (game, city_life, dispatch, missions, diagnostics), `_residents` (3), `bad` (dont `dispatch.gd:404` sans passer par `_degrade`), `_mood` / `_tax` / `_demand_bonus` écrits par `missions` (interface).
- Cycles : modules ↔ game ; fonctions vides de `city_build` redéfinies plus bas ; economy ↔ citizens ; faillite → `_degrade` → expulsion.
- Ordre quotidien : double chemin d'appel de `economy.on_day` ; effets et statistiques cadencés en temps réel.
- Consolidations préalables C1 à C7 (identifiants, état des bâtiments, population, caisse, ordre quotidien, accès au trafic, règles hors interface) ; 5 modules candidats (registre d'identités, horloge, grand livre, démographie, bus d'événements).

## Conclusions principales de la phase 4
- Chaîne `game` conservée mais gelée ; trois couches : état et règles, orchestration, présentation.
- Un écrivain par donnée (tableau §4) ; totaux calculés.
- 4 nouveaux fichiers : `sim_clock.gd` (temps simulé, ordre quotidien fixe), `registry.gd` (identifiants stables), `ledger.gd` (caisse unique), `demography.gd` (cycle de vie). Bus d'événements, état des bâtiments, indicateurs et politiques consolidés dans `events.gd` et `city_life.gd`.
- Sauvegarde v11 atomique avec chaîne de migrations depuis v1–v10.
- Décisions proposées : P4-D1 effets en temps simulé (B) ; P4-D2 v11 à sens unique avec `.bak` (A) ; P4-D3 rattrapage plafonné à 4 jours par image (B) ; P4-D4 `_bld` reste un dictionnaire avec schéma (A).

## Conclusions principales de la phase 5.1
- Population = somme des ménages pondérés ; `_residents`, `outflow` agrégé et groupes anonymes supprimés.
- Personnes (toutes, identifiant, naissance, statut) distinctes des agents (≤ 10 000, visibles et mobiles).
- Cycle de vie : naissances (bornées par la place), décès naturels (Gompertz, e₀ 80–86 ans), passages 3 / 18 / 25 / 64 ans, décohabitation, couples, séparations ; traitement mensuel lissé sur 30 jours.
- Ménages pondérés : détachement binomial, fusion mensuelle, plafond 20 000 enregistrements.
- Arrivées = demande quotidienne bornée, satisfaite seulement avec un logement ; départs par décision de ménage.
- Réponses du propriétaire (9 déc.) : P5.1-D1 6 min = 1 an (3 jours de jeu), confirmé ; P5.1-D2 décès naturels et décès liés aux incidents mal secourus (incendie, criminalité, maladie, précarité), avec plafonds, grâce, blessés graves d'abord, réglage de difficulté ; la décision antérieure « pas de décès dans les secours » est levée ; P5.1-D3 sexe, procréation femme-homme et femme-femme, pas homme-homme.

## Conclusions principales de la phase 5.2
- Entreprise = entité (`fid`) dans un local ; local vacant possible ; ouverture selon la demande du quartier ; fermeture → licenciements, local vacant, reprise après 2 jours au moins ; plus de dégradation directe par la faillite.
- Constat nouveau : l'effectif payé (`accounts`, `economy.gd:131`) est un taux de remplissage moyen de la ville, sans lien avec les titulaires réels.
- Postes par (entreprise, niveau), 3 qualifications ; recrutement par l'entreprise (trajet + qualification) ; salaire unique versé = reçu ; charges 45 % hors budget municipal.
- Budget complet du ménage (unités de consommation, 7 postes de dépense, épargne, dette, impayés) ; dépenses → recettes des commerces du quartier (le lendemain).
- Stocks et prix par secteur au niveau de la ville, bornés ; impôt des entreprises sur le chiffre d'affaires, encaissé par le grand livre.

## Conclusions principales de la phase 5.3
- Logements par (bâtiment, type : studio, T2–T3, T4–T5), 2 par étage-case, capacité totale préservée ; calculés à partir de la géométrie (non sauvegardés).
- Statuts D2 : occupé, vacant, abandonné (vacant > 6 jours et PV < 30), condamné (PV < 10) ; `bad` retiré ; usure par âge et vacance ; entretien privé seulement si occupation ≥ 50 %.
- Bail (loyer fixé à l'entrée, révision plafonnée à 3 % par mois) ; qualité ; recherche multicritère ; logement social sous plafond de ressources ; aide au logement (25 % du revenu, plafond 60 % du loyer).
- Précarité suivie par ménage : difficulté → impayé → procédure (3 mois) → expulsion (1 mois) → relogé, hébergé ou à la rue ; sans-abri = personnes à l'état « Rue ».
- Valeur foncière = valeur d'usage × tension, lissée, sans hausse sans demande ; demande résidentielle issue des ménages en recherche.

## Conclusions principales de la phase 5.4
- Institutions (école, clinique, commissariat, caserne, dépôt de bus, foyer) : capacité × niveau × budget × taux d'effectif × état ; qualité ; horaires ; files d'attente.
- Couverture par distance réseau (recherche multi-sources dans `routes.gd`) au lieu du disque ; parcs et monuments gardent le disque.
- Éducation : crèche 0–2 ans, école 3–17 ans, liste d'attente ; acquis `edu` → qualification à 18 ans (lien 5.2).
- Santé individuelle abstraite : besoins selon l'âge, la pollution, l'insalubrité et la précarité ; consultations ; malaises si attente longue ; mortalité pondérée (lien 5.1).
- Secours : unités plafonnées par les effectifs ; attente mesurée ; nouveaux incidents « agression » et « détresse à la rue ».
- Aides : programmes avec financeur nommé (corrige SER-10). Constat d'échelle : l'impôt vaut 0,66 à 1,76 € par habitant et par mois, une aide chômage 950 € ; d'où la recommandation d'aides nationales hors trésorerie, programmes municipaux via le grand livre.
- Pannes des réseaux liées à l'état et au budget, réglage « Réduites » par défaut ; investissement effectif après chantier puis recrutement.
- Décisions retenues : P5.4-D1 à P5.4-D5 (voir ci-dessus).

## Conclusions principales de la phase 5.5
- Demande séparée de la simulation physique (déjà amorcée : `citizens._emit` → `city_sim`, `fleet`, `peds`) ; motifs santé et démarches ajoutés en fin d'énumération.
- Choix modal par coût généralisé (temps, attente, confort, coût ÷ valeur du temps) et logit ; un mode indisponible n'est jamais proposé ; mode habituel pour travail et école, réévalué au mois ou sur événement.
- Voitures par ménage (0–2) selon revenu, densité, adultes et desserte ; coût 180 € par voiture et par mois.
- Bus : nombre par ligne et tarif réglés par le joueur, une correspondance, ponctualité ; recettes à l'échelle de jeu.
- Congestion par quartier tirée de la copie du trafic (corrige aussi A9) ; incidents qui bloquent une cellule et forcent des détours.
- Livraisons reliées aux stocks (camion = lot) ; accessibilité équitable par profil ; émissions par véhicule-kilomètre.
- Décisions retenues : P5.5-D1 à P5.5-D5 (voir ci-dessus).

## Conclusions principales de la phase 5.6
- Préférences légères bornées (prix, transport, sociabilité, loisirs, bruit, attachement), effet ± 30 % au plus.
- Liens plafonnés (6 hors famille) pour les agents : collègues, voisins, amis par co-présence ; intensité qui s'use ; capital social agrégé pour les ménages pondérés.
- Activités par score (attrait, coût de trajet, surcharge, amis) ; capacité des lieux ; trois équipements nouveaux (bibliothèque, salle des fêtes, maison des associations) ; participation associative et bénévoles de la soupe populaire.
- Satisfaction en sept dimensions qui reprennent les termes actuels de `_fx_sat` ; globale recalée sur la révision 17 (± 3 points) pour protéger le réglage du moral du 4 décembre ; stress.
- Risque d'isolement (indicateur simulé, agrégé) ; plaintes par quartier avec résolution, puis tensions ; événements collectifs ; `_mood` écrit par un seul module.
- Décisions retenues : P5.6-D1 à P5.6-D4 (voir ci-dessus).

## Conclusions principales de la phase 5.7
- Constat : l'air est recalculé de zéro à chaque passe (`city_life.gd:962`), sans vent, sans trafic ni chauffage ; la météo est purement visuelle (A7).
- Sources : industrie selon l'activité, centrale selon la charge, trafic (5.5), chauffage selon la saison et la génération, chantiers, vie nocturne.
- Air persistant sur la grille 64 × 64 : dépôt, diffusion, vent, relief, verdure ; calé sur la révision 17 (± 10 %).
- Sols pollués persistants avec dépollution ; qualité par plan d'eau ; eau potable dégradée si traitement insuffisant.
- Bruit de jour et de nuit, écrans bâtis, exposition des logements et établissements sensibles.
- `climate.gd` décide la météo (saisons par mois calendaire, température, pluie, vent) ; `weather.gd` affiche. Canicule, inondation, sécheresse, réglage « Réduits » par défaut.
- Exposition × vulnérabilité → besoins de soins (5.4) ; « risque sanitaire simulé » par quartier.
- Décisions retenues : P5.7-D1 à P5.7-D4 (voir ci-dessus).

## Conclusions principales de la phase 5.8
- Constats : caisse écrite par 8 endroits ; investissements payés d'un coup ; impôts bornés à 20 par l'interface mais à 25 par les dilemmes (`missions.gd:784`) ; faillite = jeu à l'arrêt à 6 mois ; le dilemme « canicule » nomme un organisme réel (`missions.gd:699`).
- Budget en sections dans le grand livre ; épargne brute ; investissements de plus de 5 000 payés par tranches pendant le chantier.
- Impôt foncier (nouveau, taux bas) répercuté dans les loyers aux révisions ; effets fiscaux différés d'un mois et réactions des ménages et entreprises.
- Politiques comme données (catalogue de 12, crochets, résultat mesuré) ; dilemmes branchés dessus ; type d'entreprise « Bâtiment et travaux » pour les commandes publiques.
- Administration (4 services, dossiers, délais) ; opinion par groupe et quartier avec biais de récence ; élections réglables ; consultations, pétitions, manifestations ; état de crise ; tutelle au lieu de l'arrêt du jeu.
- Vie politique : partis fictifs, promesses, candidat du joueur, vote selon les revendications ; la liste élue donne la direction du mandat ; seule fin de partie : faillite durable.
- Décisions retenues : P5.8-D1 à P5.8-D7 (voir ci-dessus).

## Conclusions principales de la phase 6
- Assemblage des interactions décidées en 5.1 à 5.8, sans règle nouvelle : matrice 8 × 8 et 53 fiches à 10 champs.
- Règle de livraison déterministe : même jour pour les abonnés de priorité supérieure, lendemain sinon ; ordre quotidien consolidé (priorités 10 à 80) ; écart justifié avec l'ordre indicatif du cahier (économie avant démographie).
- Exemple obligatoire « fermeture d'entreprise » en 17 étapes datées, chacune avec mécanisme, événement, fichier et test ; contrôles du cahier (pas de double licenciement, liens valides, effets différés, sauvegarde).
- Quatre autres scénarios du cahier ; boucles de rétroaction et amortisseurs ; catalogue consolidé des événements ; 10 tests d'intégration.
- Manques relevés : M1 chômage (années de vie) contre droits (mois) ; M2 proratisation des vrais mois ; M3 drapeau de rattrapage ; M4 facteur d'échelle unique des flux en euros.
- Décisions retenues : P6-D1 A (départ pour chômage selon les années de vie, droits selon les mois, plafond 2 % des ménages par an) ; P6-D2 A (livraison le jour même aux priorités supérieures, le lendemain sinon).

## Conclusions principales de la phase 7
- Constats : écriture directe non atomique (`game_scene.gd:791`) ; une seule référence cassée fait recréer toute la population (`citizens.gd:1116-1129`) ; aucun état de générateur aléatoire sauvegardé, missions sur le générateur global ; date de sauvegarde en heure locale ; écran des emplacements qui analyse chaque fichier entier ; aucune sauvegarde automatique ; aucune gestion de la fenêtre réduite.
- Mesuré : `ville_8.json` = 454 Ko pour 1 391 bâtiments et 4 213 agents (265 o par bâtiment, 27 o par agent) ; `"version": 10.0` écrit en flottant ; couleurs en flottants 32 bits élargis.
- Données classées en persistantes, temporaires et recalculables ; identifiants stables jamais réutilisés ; inventaire des références avec réparation une par une et rapport de chargement.
- Format v11 : bloc `meta` en tête (lecture rapide, empreinte SHA-256, `saved_unix`), horloge, registre et états des générateurs, file des événements du lendemain ; écriture atomique en 6 étapes ; taille prévue ≈ 2 Mo à 10 000 personnes.
- Migrations par saut ; versions 1 à 10 rendues explicites ; v10 → v11 en 14 étapes consolidées depuis 5.1 à 5.8 ; fichier v10 jamais réécrit ; calendrier réel migré sans perte d'échéance ; facteur d'échelle unique `ECHELLE_EUROS` (M4) ; proratisation (M2) ; drapeau de rattrapage (M3).
- Performances : mesures de la phase 2 (machine sans carte graphique) ; volumes ; calculs individuels, par quartier et agrégés ; somme des cibles de la journée ≈ 23 ms contre 15 ms de plafond, d'où la répartition des étapes sur plusieurs images ; mémoire sans risque (< 5 Mo ajoutés) ; Gestion 26 ms ; rattrapage ≈ 4,4 s pour 30 jours (cible ≤ 10 s) ; multithreading seulement sur dépassement mesuré.
- Tests proposés : T-SAV-01 à 15, T-PERF-01 à 10 (aucun exécuté).
- Décisions retenues : P7-D1 à P7-D6, option A pour chacune (voir ci-dessus).

## Conclusions principales de la phase 8
- Base de non-régression : les 12 tests existants, exécutés le 9 déc. sur la révision 17 (seuls tests réellement exécutés) ; devenir de chacun en v11.
- Trois niveaux (unitaire, intégration, simulation) ; méthode identique aux tests existants (scripts sans affichage) ; ville de référence, avance du temps sans attente (`run_days`), forçage d'états.
- 12 invariants vérifiés après chaque jour simulé (population, ménages, postes, grand livre, références, identifiants, bornes, causes, liens, effets uniques).
- 13 fiches obligatoires T-OBL-01 à 13 avec les 9 rubriques ; résultat observé « Non exécuté » partout, couverture actuelle indiquée.
- 10 tests de simulation T-SIM ; catalogue des ≈ 190 tests des phases 5 à 7 classés par fichier et par niveau ; contrôles du code ; tests réservés au PC du propriétaire ; critères de livraison d'un lot ; registre des exécutions.
- Décisions retenues : P8-D1 à P8-D3, option A pour chacune (voir ci-dessus).

## Conclusions principales de la phase 9
- 52 interventions en 11 lots (L0 référence, L1 données communes, L2 à L8 dimensions dans l'ordre du cahier des charges, L9 stabilisation, L10 création de carte), chacune avec les 12 rubriques demandées.
- Classement : criticité, importance, dépendances, risque de régression, coût (S, M, L), gain, priorité P0 à P3 ; estimation de 145 à 280 jours [PI].
- L1 (P0) : corrections ponctuelles, horloge, calendrier réel, registre, bus d'événements, grand livre, générateurs, sauvegarde v11, état des bâtiments, instantané du trafic, sauvegarde automatique et fenêtre réduite.
- Cycle obligatoire par intervention (§15 du prompt maître), conditions de passage, correspondance avec les constats A3 à A11, D2, D3, M1 à M4, R4.
- Décisions retenues : P9-D1 à P9-D3, option A pour chacune (voir ci-dessus).

## Points en attente
- Modèle de temps décidé le 10 déc. (voir les décisions validées) ; intégré à la phase 7 (calendrier, rattrapage, fenêtre réduite) ; reste à intégrer à l'horloge (P4) et à la feuille de route (phase 9).
- Corrections faites en phase 5.2 : références de ligne recalées dans la matrice (ECO-18 : `city_life.gd:71, 64, 131`) et la cartographie (chômage : `city_life.gd:83`).
- Correction faite en phase 5.1 : lignes `inflow` / `outflow` de la matrice (DEM-10, DEM-11) recalées sur `city_life.gd:343-344`.
- Mode de création de carte : à inscrire dans la feuille de route (phase 9), recommandation acceptée avec la validation de la phase 2.
- Captures d'interface (test_ui, test_ui_rapide) : à lancer sur le PC du propriétaire.
- Mesure du rendu sur la GTX 1050 Ti du propriétaire, et séquences de mesure de la phase 7 (07_02, §12.2) : fenêtre réduite, sauvegarde de 2 Mo, rattrapage de 30 jours.

## Prochaine action autorisée
Dossier de conception validé en entier le 10 déc. 2026. Développement lancé avec l'accord du propriétaire (10 déc.).

## Interventions de développement
| Intervention | Rapport | État |
|---|---|---|
| I-00-01 — Point de référence et tests existants | `rapports/I-00-01_RAPPORT.md` | **VALIDÉE le 10 déc. 2026** |
| I-00-03 — Socle de tests | `rapports/I-00-03_RAPPORT.md` | **VALIDÉE le 10 déc. 2026** |
| I-00-02 — Mesures sur le PC du propriétaire | `rapports/I-00-02_RAPPORT.md` | **CLOSE le 10 déc. 2026 par décision du propriétaire, avec réserves** (§5 du rapport) |
| I-01-01 — Corrections ponctuelles avérées | `rapports/I-01-01_RAPPORT.md` | **VALIDÉE le 11 déc. 2026** |
| I-01-02 — Horloge et ordre quotidien fixe | `rapports/I-01-02_RAPPORT.md` | **VALIDÉE le 11 déc. 2026** |
| I-01-03 — Calendrier réel et proratisation | `rapports/I-01-03_RAPPORT.md` | **VALIDÉE le 11 déc. 2026** |
| I-01-04 — Registre et identifiants stables | `rapports/I-01-04_RAPPORT.md` | **VALIDÉE le 11 déc. 2026** |
| I-01-07 — Générateurs aléatoires par système | `rapports/I-01-07_RAPPORT.md` | **VALIDÉE le 11 déc. 2026** (option A pour `test_phase3b` : graine fixée) |
| I-01-05 — Bus d'événements | `rapports/I-01-05_RAPPORT.md` | **VALIDÉE le 11 déc. 2026** |
| I-01-06 — Grand livre | `rapports/I-01-06_RAPPORT.md` | **VALIDÉE le 12 déc. 2026** (option A pour `test_phase45` : case de valeur foncière > 0) |
| I-01-08 — Sauvegarde au format 11 | `rapports/I-01-08_RAPPORT.md` | **VALIDÉE le 12 déc. 2026** (D-1 A : tests adaptés au format 11 ; D-2 A : disposition gardée) ; étiquette `I-01-08` |
| I-01-09 — État des bâtiments : `hp` et `occ`, retrait de `bad` | `rapports/I-01-09_RAPPORT.md` | **VALIDÉE le 12 déc. 2026** (D-3 A à D-6 A ; correctif I-01-08 inclus) ; étiquette `I-01-09` |
| I-01-10 — Instantané du trafic | `rapports/I-01-10_RAPPORT.md` | **VALIDÉE le 12 déc. 2026** ; étiquette `I-01-10` |
| I-01-11 — Sauvegarde automatique et fenêtre réduite | `rapports/I-01-11_RAPPORT.md` | **VALIDÉE** le 12 déc. (décision D-7 A) ; rapport du lot : `rapports/L1_RAPPORT_DE_LOT.md` |

- Point de restauration : dépôt git local `/home/user/CITE` (aucun dépôt distant), étiquette `ref-rev17` ; `.godot/` et `*.zip` exclus.
- Résultat I-00-01 : copie de travail identique à l'archive de la révision 17 (plus 11 images d'aperçu) ; 12 tests existants identiques au 9 déc. ; `test_input` 38 / 38 en fenêtre en un seul passage.

- Résultat I-00-03 : 5 fichiers neufs dans `outils/tests/` (aucun fichier de `bench/` modifié) ; `test_socle` 15 / 15 ; contrôle du code sans règle active, comptes de départ notés.

- I-00-02 : outil `outils/tests/mesure_pc.gd` ajouté (profils 1 000, 10 000 et 25 000 habitants ; densité de zone 0, 1 ou 2 pour loger la population ; temps réel de chaque image, rendu CPU et GPU ; CSV dans `user://mesures`). Essayé sans affichage sur la machine de travail : il fonctionne, mais les temps de rendu n'y valent rien (pas de carte graphique). Paquet `CITE-I-00-02-outils-mesure.zip` (non versionné, recréable depuis git).

- Essai 1 reçu (profil 1 000) : GPU 88,6 ms par image contre 2,3 ms de rendu côté processeur, 11,6 images/s ; faussé par la mesure intégrée lancée pendant l'essai et par la météo libre. `mesure_pc.gd` fixe désormais la météo (clair par défaut, option `--meteo`). Détail : `rapports/journaux_I-00-02/essai1_profil_1000.md`.
- Essai 2 valable (profil 1 000, météo fixe, réglages NVIDIA) : 13,0 img/s, GPU 71,3 ms (99e centile 75), rendu processeur 2,0 ms ; la ville passe de 1 000 à 4 549 habitants pendant l'essai. Détail : `rapports/journaux_I-00-02/essai2_profil_1000.md`. 
- Profils 10 000 et 25 000 reçus (journaux `mesure_*.txt`, nom d'utilisateur masqué) : 10 000 → 15 877 habitants, 19,4 img/s, GPU 48,4 ms (99e centile 101), rendu processeur 2,7 ms ; 25 000 → 28 232 habitants, 13,2 img/s, GPU 72,3 ms (99e centile 76), rendu processeur 3,8 ms. Écart du profil 10 000 (GPU plus bas mais irrégulier) à expliquer avec les CSV. Résultats de la série 1 : voir la ligne suivante.
- CSV analysés (`journaux_I-00-02/analyse_csv_serie1.md`) : la qualité automatique du jeu changeait les réglages pendant les essais ; série 1 non retenue comme référence. `mesure_pc.gd` corrigé (option `--qualite`, qualité automatique coupée, niveau enregistré). Série 2 demandée : profils 1 000, 10 000, 25 000 en qualité 0, et 25 000 en qualité 6, avec suivi `nvidia-smi`. Restent aussi : affichage de `config_pc.ps1`, étapes 3 à 5.
- 10 déc. : le propriétaire indique avoir refait les 4 mesures de la série 2 et les valide. Fichiers pas encore reçus : valeurs non vérifiées, non reportées. Étapes 3 à 5 (audit, captures, fenêtre réduite) lancées ensuite.

**Lot L0 terminé le 10 déc. 2026, sur décision explicite du propriétaire** (« passe le lot L0 en terminé »). Étiquette git `L0`, archive `CITE-L0.zip` (décision P9-D2), SHA-256 `726777ca…e0e859`, faite depuis l'étiquette (la ligne ci-présente vient du commit suivant).

Réserves de I-00-02 à lever (rapport, §5) : fichiers de la série 2 et `gpu.csv` (requis avant I-01-02), `test_audit`, captures d'interface, fenêtre réduite (requis avant I-01-11), pilote NVIDIA de 2021.

I-01-01 lancée sur accord du propriétaire (« oui lance I-01-01 »). Résultat : borne d'impôt des dilemmes à 20, texte « canicule » sans organisme réel, sauvegarde d'une ville vide sans erreur ; format de sauvegarde inchangé ; contrôles C-08 et C-09 bloquants ; `test_i0101` 10/10 ; tests existants verts (`test_phase3b` 26/26 seul, 25/26 en parallèle). Point de restauration `avant-I-01-01`.

I-01-01 validée le 11 déc. (étiquette `I-01-01`). I-01-02 lancée le 11 déc. sur décision du propriétaire (« lance I-01-02 »), **sans les mesures de référence du PC du propriétaire** (précondition levée par sa décision) : les comparaisons de performance se font sur la machine de travail.

Résultat I-01-02 : `bench/sim_clock.gd` (nouveau) ; `_end_of_day` devenu abonnements aux priorités de la phase 6 ; `_eco_due` supprimé ; sauvegarde précédée de la fin de la journée en cours ; format de sauvegarde inchangé. Comparaison 30 jours : 1,83 % au plus (variation naturelle entre deux passages du même code : jusqu'à 1,83 %). `test_i0102` 15/15 ; horloge 5,67 ms au plus par image (6,01 ms au premier passage, étape « économie » seule). Tests existants verts ; `test_input` a planté une fois (Flânerie), 38/38 relancé. Effets de la ville laissés en temps réel (hors périmètre). Point de restauration `avant-I-01-02`.

I-01-02 validée le 11 déc. (étiquette `I-01-02`). I-01-03 lancée le 11 déc. sur accord du propriétaire.

Résultat I-01-03 (rapport `rapports/I-01-03_RAPPORT.md`) : vrais mois de 28 à 31 jours (table dans `sim_clock.gd`, repère `_month_index` + `_month_start`) ; fin de mois aux vrais mois ; flux quotidiens, événements, comptes des entreprises et migrations au prorata du mois en cours (M2) ; date sans année ; `DEMO_YEAR_DAYS = 3` déclarée (utilisée à partir de L2) ; `DAYS_PER_MONTH` réservé à la relecture des anciennes sauvegardes (règle C-10). Sauvegarde : clé `"month_start"` ajoutée, format toujours 10 ; une sauvegarde sans cette clé est migrée selon `07_01` §8. `test_i0103` 15/15 (dont T-SAV-10) ; tests existants verts ; `test_input` 38/38 ; comparaison 30 jours : 1,72 % au plus contre I-01-02 (2,06 % entre deux passages du même code). À décider : `citizens.gd:328` (déménagements « ménages / 30 »). Constat : `run_days` ne fait pas passer d'image, donc le contrôle des emplois n'y tourne pas (INV-04 peut échouer sur une longue série ; présent avant ; à traiter avant le rattrapage d'absence). Point de restauration `avant-I-01-03`.

I-01-03 validée le 11 déc. par le propriétaire (« Validez », en réponse à « Validez-vous I-01-03, pour que je lance ensuite I-01-04 ? ») ; étiquette `I-01-03`. Décision sur `citizens.gd:328` toujours en attente (inchangé). I-01-04 lancée le 11 déc.

Résultat I-01-04 (rapport `rapports/I-01-04_RAPPORT.md`) : `bench/registry.gd` (nouveau) attribue `bid`, `pid` et `hid`, jamais réutilisés ; `_next_id` supprimé (règle C-11) ; colonnes `_pid` (citizens) et `hid` (households), avec tables identifiant → indice mises à jour aux retraits ; INV-07 étendu aux personnes et ménages. Format de sauvegarde inchangé (10) : identifiants renumérotés au chargement jusqu'au format 11 (I-01-08). `test_i0104` 17/17 (10 000 retraits, 360 jours ; contre-épreuve faite) ; tests existants verts ; `test_input` : un plantage en Flânerie (2e fois depuis I-01-02, même message), 38/38 relancé, à examiner ; comparaison 30 jours : 1,47 % au plus contre I-01-03. Point de restauration `avant-I-01-04`.

I-01-04 validée le 11 déc. par le propriétaire (« valider ok pour recommandations ») ; étiquette `I-01-04`. I-01-07 lancée le 11 déc. Toujours à décider : `citizens.gd:328`. À examiner : plantage intermittent de `test_input` en Flânerie.

Résultat I-01-07 (rapport `rapports/I-01-07_RAPPORT.md`) : `registry.rng(nom)`, un générateur par système semé depuis la graine de la partie (`_map_seed`) ; missions sans générateur global ; météo sans `randomize()` ; plus de graines fixes ; croissance, événements et logement séparés du générateur du rendu ; règles C-07 (activée) et C-12 (nouvelle). T-INT-09 : deux processus, même sauvegarde, 30 jours sans image → états identiques (2 fois) ; contre-épreuve sur l'ancien code : missions différentes. Avec des images : divergence (travail fait à l'image et en temps réel ; à décider). Rechargement dans le même processus : satisfaction recalculée avec des valeurs non sauvegardées (pour I-01-08). Comparaison 30 jours : 3,63 % contre I-01-04 (ville de référence construite autrement). `test_phase3b` échoue 2 fois sur 3 (taxis, bus) : il voyait toujours la même ville avant ; décision demandée. Point de restauration `avant-I-01-07`.

I-01-07 validée le 11 déc. par le propriétaire, avec l'option A pour `test_phase3b` (fixer sa graine dans ce seul fichier de test) ; étiquette `I-01-07`. Test modifié : `const GRAINE := 4242`, `seed(graine)` avant `_new_game`, option `-- --graine N`. Sur 11 passages : taxis 11/11, bus 9/11 (contrôle en temps réel, fragile même à graine fixe) ; décision demandée (avenant du rapport I-01-07) ; point de restauration `avant-phase3b-graine`. Option A pour le bus (prolonger de 30 s au plus) faite le 11 déc., point de restauration `avant-phase3b-bus` : 2 réussites sur 6. Cause : les voyageurs renoncent après 1 h de jeu (`GIVE_UP_H`, révision 17) alors qu'un bus repasse toutes les 6 h de jeu environ (3 abandons pour 1 montée). Option A suivante acceptée (« Oui ») : le test place lui-même un voyageur avant un bus ; prolongation retirée ; point de restauration `avant-phase3b-montee` ; 7 réussites sur 7, contre-épreuve (bus à 0 place) en échec comme attendu. **À décider plus tard (jeu, non modifié)** : patience des voyageurs 1 h de jeu contre un bus toutes les 6 h environ, donc bus probablement presque vides en partie normale. Le contrôle des taxis reste sensible à la ville (échec avec la graine 77), d'où la graine fixée à 4242 (19/19). Modification de `test_phase3b` validée le 11 déc. (« Validé ») ; étiquette `phase3b-valide`. I-01-05 (bus d'événements) lancée le 11 déc. ; point de restauration `avant-I-01-05`.

Résultat I-01-05 (rapport `rapports/I-01-05_RAPPORT.md`) : `events.gd` devient le bus des systèmes — enregistrements numérotés au format §5.2 (`post` inchangé pour les appelants, `src = "?"`), `emit_record`, `subscribe(kind, priorité, f)`, livraison P6-D2 branchée sur l'horloge (`avant_etape`, `apres_etape`, `fin_de_jour` dans `sim_clock.gd`), idempotence, cascades bornées à 3 [PI], INV-10 et INV-12 activés. Aucun module du jeu n'est encore abonné. File d'attente non sauvegardée avant le format 11 (I-01-08). `test_i0105` 22/22 (T-INT-10 avec `run_days` et à × 8) ; contre-épreuve (« tout le jour même ») : 3 échecs ; journal identique à l'octet sur 30 jours (`journal_30j.gd`, ancien et nouveau code) ; série complète verte, T-INT-09 identiques.

I-01-05 validée le 11 déc. par le propriétaire (« Validé, lance I-01-06 ») ; étiquette `I-01-05`. I-01-06 lancée le 11 déc. ; point de restauration `avant-I-01-06`.

Résultat I-01-06 (rapport `rapports/I-01-06_RAPPORT.md`) : `bench/ledger.gd`, seul écrivain de `_money` — `post`, `post_groupe` (flux quotidien, même calcul qu'avant), `post_euros` (`ECHELLE_EUROS` = 0,002, manque M4, pas encore d'appelant), `open` (nouvelle partie, chargement), `close_month` (historique 24 mois, événement « budget »). 11 écritures dans 6 fichiers converties ; C-01 activée sans exception ; INV-05 activé ; `forcer.gd` et `prof_gestion.gd` passent par « ajustement ». Mois et historique non sauvegardés avant le format 11. `test_i0106` 23/23 (écart 0 € sur 45 jours) ; bilan identique à l'octet sur 62 jours (`budget_62j.gd`, ancien et nouveau code) ; contre-épreuve C-01 faite. `test_phase45` : un contrôle échoue sur certaines villes (déjà 4/6 sur le code d'avant I-01-06, 3/3 réussis avant I-01-07) : le test reconstruit mal la valeur foncière quand le jeu l'a bornée à 0 ; décision demandée.

I-01-06 validée le 12 déc. par le propriétaire, avec l'option A pour `test_phase45` (« Validé chx A ») ; étiquette `I-01-06`. Test modifié : le contrôle « criminalité d'un commerce » choisit une case de valeur foncière > 0 ; point de restauration `avant-phase45-case`. 8 passages sur 8 réussis (villes différentes) ; contre-épreuve sur la constante 0,42 → 0,40 : échec attendu (une première contre-épreuve sur le coefficient d'éclairage était sans effet, case éclairée). Prochaine intervention de la feuille de route : I-01-08 (sauvegarde au format 11) ; ne pas commencer sans validation explicite.

Correction de `test_phase45` validée le 12 déc. par le propriétaire (« Validé, lance I-01-08 I-01-09 I-01-10 I-01-11 ») ; étiquette `phase45-valide`. Les quatre interventions sont autorisées en chaîne, chacune avec son point de restauration, ses tests et son rapport ; arrêt dès qu'une décision revient au propriétaire. La validation de I-01-11 vaudra validation du lot L1 (rapport de lot, archive zip, P9-D2 A).

I-01-08 lancée le 12 déc. ; point de restauration `avant-I-01-08`. Résultat (rapport `rapports/I-01-08_RAPPORT.md`) : `bench/save_migrations.gd` (migrations 1 → 11 pures, réparation référence par référence) ; format 11 (`meta` en tête avec empreinte SHA-256, `clock`, `registry`, `ledger`, `bus`, identifiants gardés, couleurs en hexadécimal, `version` 11) ; écriture atomique (`.tmp`, relecture, `.bak`, renommage ; `.tmp` orphelins supprimés au démarrage ; copie `ville_N.v10.json`, P7-D1) ; accord du joueur si empreinte fausse ou plus de 5 % de personnes réparées (P7-D4) ; `_slot_meta` lit 4 Ko ; satisfaction des bâtiments remise depuis le fichier après les calculs du chargement (constat I-01-07 §4.3). Sauvegardes de référence de format 10 copiées dans `outils/tests/sauvegardes_v10/` (avant tout code v11). `test_i0108` 35/35 ; journal 30 jours et budget 62 jours identiques à l'octet entre ancien et nouveau code, aussi après passage par le format 11. Série : verte sauf 5 tests ou outils qui vérifient le format 10 (`test_i0103`, `test_i0104`, `test_i0105`, `test_phase45`, `compare_determinisme.py`) : **non modifiés, décision D-1 demandée** ; disposition du fichier : **décision D-2 demandée**. Contrôle C-10 : module de migrations doté de sa propre constante `MOIS_FORMAT_10`, contrôle non modifié, 0 échec. Ne pas commencer I-01-09 sans validation.

I-01-08 validée le 12 déc. par le propriétaire (« Validez-vous I-01-08, avec l'option A pour D-1 et D-2 »). D-1 A : `test_i0103`, `test_i0104`, `test_i0105`, `test_phase45` et `compare_determinisme.py` adaptés au format 11, chaque changement commenté « Décision D-1 A du 12 déc. 2026 » ; point de restauration `avant-I-01-08-tests`, commit « I-01-08 validée », étiquette `I-01-08`. D-2 A : les clés de premier niveau du format 10 restent en place. Tests adaptés verts (15/15, 17/17, 22/22, 29/29 ; T-INT-09 identiques). Série complète relancée après l'adaptation (journaux `rapports/journaux_I-01-09/serie_apres_I-01-08/`).

I-01-09 lancée le 12 déc. ; point de restauration `avant-I-01-09`. Audit en lecture seule fait : 36 usages de `bad` dans 9 fichiers ; écrivains : `_degrade` (moral bas en fin de mois, faillite d'une entreprise), `dispatch.gd:404`, sauvegarde. Constat : retirer `_degrade` comme prévu supprime le déclin par moral bas et par faillite, alors que l'usure par vacance et l'entretien conditionnel (§C.4) ne viennent qu'avec I-04-04 (lot L3) ; décision D-3 demandée avant de modifier les règles. Série relancée après I-01-08 : verte ; `test_input` a planté une 3e fois en fin de pause (même message), 38/38 relancé seul. Étape 1 faite sans changer le comportement : accesseur `is_abandoned(b)` (`city_data.gd`), 22 lecteurs migrés ; journal, budget et état complet sur 30 jours identiques au code I-01-08 ; commit 8c8c5dc. Défaut de I-01-08 découvert par `test_phase2` (17/18) : un employeur démoli avant le contrôle du jour était écrit tel quel au format 11, et le rechargement comptait ses salariés comme réparés (7 %, accord demandé). Correctif dans `citizens.save_data` (−1 comme au format 10), point de restauration `avant-correctif-I-01-08` ; sonde et contre-épreuve (13 % avant, 0 après) ; `test_phase2` 18/18 trois fois, `test_i0108` 35/35, T-INT-09 identiques. Rapport d'étape : `rapports/I-01-09_RAPPORT.md`. `test_phase2.gd:117` vérifie qu'une faillite dégrade le bâtiment : à modifier selon D-3, avec accord.

D-3 A et correctif validés le 12 déc. (« Validé : retirer le déclin sans relais, et correctif validé ») ; point de restauration `avant-I-01-09-regles`. Fait (commit efdc43e) : statut `occ` (occupé, vacant, abandonné, condamné), `vacant_since`, `condemned_on` ; `city_life.set_occupancy` seul écrivain ; `_daily_occupancy` en fin d'usure quotidienne (abandon : vacant plus de 6 jours et `hp < 30` ; condamnation : `hp < 10` ; démolition 6 jours après) ; `city_life.damage` (incendie tardif : −20 points, `FIRE_LATE_HP` [PI]) ; `_degrade` et la remise à 0 par le moral retirés ; faillite sans dégradation ; migration `bad` → `occ` (étape 3 du passage 10 → 11, et format 11 d'avant I-01-09) ; `bad` n'est plus écrit ; règles C-02 et C-03 activées ; note de recalage ajoutée à I-04-04. `test_i0109` 20/20 (contre-épreuve faite) ; série verte sauf `test_i0104` 16/17 et `test_phase2` arrêté sur `bad`. Constat : sur 360 jours sans joueur, l'ancienne boucle démolissait environ 550 bâtiments (40 % de la ville) ; avec D-3 A, aucun. Décisions demandées : D-4 (confirmer D-3 A), D-5 (`test_i0104` : le test démolit un immeuble par mois, proposé, 17/17 hors du projet), D-6 (`test_phase2` : changements proposés, 18/18 hors du projet). Propositions dans `rapports/journaux_I-01-09/proposition_*`. Ne pas modifier ces tests sans accord ; ne pas commencer I-01-10 avant la validation de I-01-09.

D-4 A, D-5 A et D-6 A le 12 déc. (« comme recommandé ») ; point de restauration `avant-I-01-09-tests`. `test_i0104` (une démolition par mois pendant les 360 jours) et `test_phase2` (`is_abandoned` ; faillite sans dégradation) adaptés, commentés « Décision D-3 A du 12 déc. 2026 » : 17/17 et 18/18 dans le projet ; contrôle du code 0 échec. I-01-09 faite, en attente de validation ; ne pas commencer I-01-10 sans validation.

I-01-09 validée le 12 déc. par le propriétaire (« oui ») ; étiquette `I-01-09`. I-01-10 (instantané du trafic) lancée ; point de restauration `avant-I-01-10`. Fait : `city_sim.snapshot` (case de chaque emplacement de véhicule, `on_road`, part à l'arrêt, vitesse moyenne), construit en fin de `_tick_task` et publié par le fil principal quand la tâche est terminée, vidé par `_setup_agents` ; `dispatch._generate` et `_new_accident` ne lisent plus que cette copie (même tirage) ; règle C-06 activée. `test_i0110` 8/8 (T-MOB-12 : 1 000 tirages, 249 accidents, tous sur une rue ; contre-épreuve sans publication : 4 échecs). Lectures du seul nombre `stat_stopped` par d'autres modules laissées (hors A9, pour L6). Série complète verte, sauf deux échecs intermittents connus : `test_phase3` 17/19 (1 employeur trop plein, déjà vu en I-01-07 ; 19/19 trois fois relancé seul) et `test_input` planté en Flânerie (4e fois, même message ; 38/38 relancé). T-INT-09 identiques. Rapport `rapports/I-01-10_RAPPORT.md`. I-01-10 faite, en attente de validation ; ne pas commencer I-01-11 sans validation.

I-01-10 validée le 12 déc. par le propriétaire (« Validé, lance I-01-11 ») ; étiquette `I-01-10`. I-01-11 lancée ; point de restauration `avant-I-01-11`. Sa validation vaudra validation du lot L1 (rapport de lot, archive zip, P9-D2 A).

I-01-11 faite le 12 déc. (commits e3f6f99, 9bb6f42, 5306d3f ; point de restauration `avant-I-01-11`).
- **Sauvegarde automatique (P7-D2 A).** `ville_auto_a.json` et `ville_auto_b.json` en rotation (identifiants internes 101 et 102, numéro d'ordre `auto` dans « meta »). Écrite à chaque fin de mois (après l'horloge, jamais pendant une étape), à la fermeture de la fenêtre et par « Quitter » ; seulement pour une partie du joueur. Écriture sûre de I-01-08, sans vignette. Coupée sous un script de test sauf `autosave_in_tests`. Option « Sauvegarde automatique » (Paramètres › Jeu, Oui par défaut). Ligne dans l'écran de chargement ; « Continuer » la prend si elle est la plus récente (à confirmer par le propriétaire).
- **Fenêtre réduite (P7-D6 A).** 20 images par seconde [PI], rendu coupé, 3D désactivée, voitures, piétons et grues non dessinés, mesures et qualité automatique suspendues ; tout rétabli au retour.
- **Défaut trouvé et corrigé.** Des dessins forcés (`force_draw`, source non identifiée, probablement Terrain3D) passaient outre la coupure du rendu : fenêtre réduite à 10,9 images par seconde et temps de jeu × 0,55. Correction : 3D désactivée ; ensuite 20 images par seconde, × 1, −96 % de charge en rendu logiciel (indicatif).
- **Tests.** `test_i0111` 25/25 (contre-épreuve : 9 échecs) ; `test_i0111_fenetre` 7/7 sous écran virtuel ; série complète verte, avec `test_phase3` 19/19 et `test_input` 38/38 du premier coup ; `test_ui` 264 boutons, aucun sans action ; contrôle du code 10 règles, 0 échec. Invariants sur les sauvegardes du lot (3 sauvegardes de référence, 35 jours, format 11, sauvegarde automatique) : 27/27.
- **Décision D-7 : option A retenue par le propriétaire le 12 déc.** (« je prend tes recomandation », avec les deux confirmations : « Continuer » prend la sauvegarde automatique, 3D désactivée fenêtre réduite). La congestion du jour varie de 6 à 18 % d'une journée à l'autre (+1,2 %, −6,3 %, +19,4 %, −12,1 % sur quatre passages de 9 journées) : `test_i0111_fenetre` juge maintenant T-PERF-07 sur la cadence et le pas du trafic (± 1 %), la congestion est seulement notée. Passage : 9/9 (−0,03 % et −0,02 %) ; contre-épreuve (9 calculs par seconde imposés fenêtre réduite) : 2 échecs. Note ajoutée à 07_02 (§9.1 et tableau des tests).
- **Plantage connu** (`propagate_notification()` depuis un autre fil, signal 11) : une 5e fois, au démarrage d'une sonde, hors Flânerie.
- **Mesure Windows à faire :** `outils/mesure_fenetre.ps1`.
- Ne pas faire l'archive `CITE-L1.zip` ni les étiquettes `I-01-11` et `L1` avant la validation.

I-01-11 validée le 12 déc. par le propriétaire (« Validé, fais l'archive L1 »), avec D-7 A et les deux confirmations ; étiquette `I-01-11`.

**Lot L1 terminé et validé le 12 déc. 2026** (la validation de I-01-11 vaut validation du lot ; rapport `rapports/L1_RAPPORT_DE_LOT.md`). Étiquette git `L1`, archive `CITE-L1.zip` (décision P9-D2, 51,7 Mo, 1 320 fichiers, contrôle d'intégrité sans erreur), SHA-256 `07edb931ecfb7414274bcb83b2e7d3230899752e13513447284edfaea8f508d1`, faite depuis l'étiquette (la ligne ci-présente vient du commit suivant).
Réserves ouvertes à la fin du lot (rapport du lot, §7) : mesure Windows de la fenêtre réduite (`outils/mesure_fenetre.ps1`), série 2 des mesures de rendu et `gpu.csv`, `test_audit`, captures de `test_ui` ; source des dessins forcés ; plantage intermittent `propagate_notification()` ; `test_phase3` parfois 17/19.

**Lot L2 (démographie).** I-02-01 (personnes datées) lancée le 12 déc. (« ok lance I-02-01 ») ; point de restauration `avant-I-02-01`. Audit fait (`rapports/I-02-01_RAPPORT.md`) : pas de vieillissement en jeu avant I-02-03 (parade de la feuille de route) ; format 11 complété au chargement comme en I-01-09 ; générateur « personnes » à part. **En attente : D-8** (tirage des âges : la « pyramide de référence » de 05_01 n'est définie nulle part) **et D-9** (statuts étudiant et inactif maintenant ou avec 05_02).

I-02-01 faite le 13 déc. (commit a9d93e3), avec D-8 A et D-9 A, et sans vieillissement en jeu avant I-02-03 (« oui vasy »). Rapport : `rapports/I-02-01_RAPPORT.md`. **En attente de validation.**
- Personnes datées dans `citizens.gd` : `_birth`, `_sex`, `_status`, `_hurt`, `_unemp`, `_lfail`. `_age` est dérivé du statut et n'est plus écrit qu'à la création, au retrait et au passage d'âge (règle C-13). La fonction `passage()` est prête, mais le jeu ne l'appelle pas encore (I-02-03).
- Étape 4 de la migration (`save_migrations._personnes_datees`) ; un format 11 d'avant I-02-01 est complété au chargement ; la réparation porte les nouveaux champs.
- Générateur « personnes » à part. Le jeu se comporte exactement comme avant : même partie de 30 jours avec l'ancien et le nouveau code, états identiques hors nouveaux champs.
- Tests : `test_i0201` 24/24 (contre-épreuve : 3 échecs attendus) ; série complète verte.
- `test_input` n'a pas pu aller au bout : plantage connu `propagate_notification()`, 3 fois sur 3 avec le nouveau code et 2 sur 2 avec l'ancien. 10 occurrences en tout. Recherche de la cause proposée dans une intervention à part (décision du propriétaire).

I-02-01 validée le 13 déc. par le propriétaire (« Validé, lance I-02-02 ») ; étiquette `I-02-01`. I-02-02 (ménages pondérés et population unique) lancée ; point de restauration `avant-I-02-02`.
I-02-02 : audit fait (`rapports/I-02-02_RAPPORT.md`). Constat : habitants « fantômes » (`ville_6` : 4 001 affichés pour 2 931 personnes). **En attente : D-10** (pilotage des arrivées et des départs jusqu'à I-02-05), **D-11** (forme des ménages pondérés), **D-12** (adapter 4 contrôles de `test_menages`).

I-02-02 réalisée le 13 déc. avec D-10 A, D-11 A et D-12 A (« oui vasy, je prends tes recommandations »). Commits 9c6f7ba, b47157c, e7df88c, puis deux correctifs trouvés par la série : 8a02c92 (la sauvegarde ne modifie plus `_pop`) et c416405 (au chargement, les effets utilisent la population de la ville chargée). Rapport : `rapports/I-02-02_RAPPORT.md`. **En attente de validation et de la décision D-13.**
- `_residents` devient `_settle_demand`, la demande d'installation ; la population est la somme des ménages (Σ taille × poids, INV-01). Règle C-05 active (12 règles).
- Ménages pondérés : une seule table de personnes, les agents en tête ; `weight` et `formed` par ménage ; fusion tous les 3 jours (`HH_RECORDS_MAX` = 20 000 [PI]) ; groupes anonymes retirés.
- Migration, étape 5 : les habitants sans ménage deviennent des ménages (`ville_6` : 1 072 personnes → 490 ménages, population 4 003 pour 4 001).
- Tests : `test_i0202` 19/19 ; série verte dans une copie où les tests portent les retouches D-13 ; ancien et nouveau code à ± 1 % sur `ville_8` (30 jours) ; contre-épreuve : 3 défauts repérés.
- **D-13 (en attente)** : 14 fichiers de `outils/tests/` écrivent encore `g._residents`, et `test_menages` (8 contrôles) et `test_i0108` (T-SAV-04) supposent qu'une personne est un agent. Recommandation : A, retouches minimales (`journaux_I-02-02/D-13/retouches_D-13.diff`).
- Constats ouverts :
  - `test_phase3`, employeurs « trop pleins » : 2 échecs sur 20 passages (ancien code : 0 sur 9), cause non trouvée ;
  - `test_phase45` : accident non produit une fois sur sept ;
  - `_housing` d'avant le chargement : défaut ancien, non corrigé ;
  - plantage connu de `test_input`.

I-02-02 validée le 13 déc. par le propriétaire, avec l'option A pour D-13 (« Validez I-02-02 avec l'option A pour D-13 »). Les retouches D-13 sont appliquées dans le projet ; ce sont les 16 fichiers de tests qui ont tourné dans la série. Contrôle dans le projet : `test_menages` 20/20, `test_i0108` 35/35, contrôle du code 12 règles et 0 échec. Étiquette `I-02-02`. Prochaine intervention du lot L2 : I-02-03 (naissances et décès), à lancer sur demande. Constats ouverts : `test_phase3` (employeurs trop pleins, 2 sur 20), `test_phase45` (accident, 1 sur 7), `_housing` au chargement, plantage de `test_input`.

I-02-03 (naissances, vieillissement, décès) lancée le 13 déc. (« ok lance I-02-03 ») ; point de restauration `avant-I-02-03` (commit 21a04b9). Audit fait (`rapports/I-02-03_RAPPORT.md`) :
- la table de mortalité de 05_01 donne 85,9 et 80,5 ans (calcul indépendant) ;
- sur la structure d'âge tirée par le jeu : natalité attendue 12,0 ‰, mortalité 5,0 ‰ ;
- sans règle nouvelle, la demande d'installation effacerait le solde naturel.

Décisions D-14 à D-18 : options A accordées le 13 déc. (« oui vasy, je prends tes recommandations »).

I-02-03 faite le 13 déc. (commits 379eb9f, bc98e92, d4e0158, a4f4c22). Rapport : `rapports/I-02-03_RAPPORT.md` ; journaux : `rapports/journaux_I-02-03/`.
- Nouveau `bench/demography.gd`, étape « démographie » à la priorité 40 de l'horloge. Chaque jour, un tiers des ménages : décès (table de 05_01), passage d'âge, naissance (§C.3).
- D-14 A (la demande d'installation suit le solde naturel) ; D-15 A (enfants sans adulte placés, départ compté) ; D-16 A (décès liés aux incidents, incendie et malaise, avec les garde-fous de §C.4 bis et le réglage « Décès liés aux incidents », « Réduits » par défaut).
- La démographie ne traite pas deux fois un jour rejoué (dernier jour traité, sauvegardé).
- Sauvegarde : clé facultative `demo`, pas de migration. Contrôle du code : règle C-14, 13 règles et 0 échec.
- Retouche D-18 A appliquée à `test_i0201` : 24/24 dans le projet.
- `test_i0203` 35/38. Échecs : T-DEM-13 (5,0 à 5,6 ms ramenés à 10 000, pour 2 ms) et T-DEM-09 (natalité 2,9 ‰, mortalité 13,1 à 13,6 ‰ sur 72 jours). T-DEM-15 non exécuté.
- Série : tout vert, sauf `test_i0102` (ordre du jour sans « démographie », D-19) et le plantage connu de `test_input`. T-INT-09 IDENTIQUES. Contre-épreuve : 3 défauts repérés, le 3ᵉ après renfort de T-DEM-02.

I-02-03 validée le 13 déc. par le propriétaire, avec les options A pour D-19 à D-22 (« Validez I-02-03, +  options A pour D-19, D-20, D-21 et D-22 »).
- D-19 A : `test_i0102` retouché (3 lignes), 15/15 dans le projet.
- D-20 A : T-DEM-09 en deux temps dans `test_i0203`, soit la mortalité sur 18 jours et les naissances de la 1ʳᵉ année ; le contrôle sur 72 jours revient en I-02-04.
- D-21 A : coût gardé tel quel ; T-DEM-13 reste en échec sur la machine de travail jusqu'à la mesure sur le PC du propriétaire.
- D-22 A : règle §C.8 gardée jusqu'à 5.3.
- `test_i0203` 37/38 dans le projet. Étiquette `I-02-03`.
- Prochaine intervention du lot L2 : I-02-04 (formation et séparation des ménages), à lancer sur demande.

I-02-04 (formation et séparation des ménages) lancée le 13 déc. (« vasy je valide ») ; point de restauration `avant-I-02-04` (commit f0c5728). Audit fait (`rapports/I-02-04_RAPPORT.md`, sonde `rapports/journaux_I-02-04/audit/`) :
- ville de jeu de 4 062 habitants : 650 jeunes de 18 à 30 ans chez leurs parents au 60ᵉ jour, 602 ménages de 3 adultes ou plus ; plus de 5 000 places libres ;
- un jeune chômeur (950 €) ne trouve aucun logement d'une personne sous 40 % de son revenu.

Décisions D-23 à D-27 : options A accordées le 13 déc. (« oui vasy, je prends tes recommandations ») :
- **D-23 A** : le couple, ce sont les deux adultes les plus âgés à 5 ans d'écart au plus ; partenaire à ± 5 ans ; pas de champ nouveau ;
- **D-24 A** : événements `menage_forme` (motif) et `menage_separe` (05_01 §J) ;
- **D-25 A** : sans logement assez grand, pas de couple cette année ;
- **D-26 A** : ménages pondérés, copies détachées une à une, 20 au plus par ménage et par année ;
- **D-27 A** : règle des arrivées (40 %, puis 54 %) sur le revenu propre du jeune (salaire du profil, sinon 950 €).

Réalisation (commits 791bbf4, f6e117a) : transitions de §C.6 dans `demography.gd` (départ du foyer, mise en couple, recomposition, séparation, partenaire venu d'ailleurs) ; 9 fonctions dans `citizens.gd` (règle C-14) ; événements et résumé de la semaine ; deux tableaux dans Gestion, page Logement ; compteurs dans la clé `demo` (format 11 inchangé). Nouveau `test_i0204` : 30/30. Dans `test_i0203`, contrôle de T-DEM-09 sur 72 jours remis (D-20 A) : 35 ou 36/40 selon le passage (4 passages). Série : tout vert sauf `test_i0203` ; T-INT-09 IDENTIQUES ; `test_input` 38/38 sans plantage ; contrôle du code 13 règles, 0 échec. Contre-épreuve : 3 défauts repérés.

**En attente (rapport §8) :**
- **D-28** : le contrôle D-14 A de `test_i0203` ignore les partenaires venus d'ailleurs et les départs faute de logement (ajouter les deux termes) ;
- **D-29** : deux chargements du même fichier divergent, défaut antérieur à I-02-04 (grilles d'effets recalculées différemment) ; intervention courte et séparée proposée ;
- **D-30** : T-DEM-09 sur 72 jours, natalité 5,1 à 5,5 ‰ (2,9 ‰ avant) et mortalité 12,9 à 13,2 ‰, à la borne ; échec connu jusqu'à I-09-02 proposé ;
- **D-31** : coût 18 à 21 ms par jour à 10 000 personnes (5,1 ms avant) ; découpage en 4 tranches (05_01 §F.4) proposé dans une intervention dédiée ;
- **D-32** : une personne qui change de ménage change de jour de traitement (436 intervalles de 1 ou 2 jours, 126 de 4 à 6, sur 30 jours) ; à traiter avec D-31 proposé.

Constats ouverts ajoutés : T-PERF-02 à la limite (1 échec sur 5 mesures) ; une ville de jeu perd des habitants par le solde naturel (D-20, D-22).

I-02-04 validée le 13 déc. par le propriétaire, avec les options A pour D-28 à D-32 (« Je valide I-02-04, options A pour D-28 à D-32 »).
- D-28 A : contrôle D-14 A de `test_i0203` complété (+ partenaires venus d'ailleurs − partis faute de logement) ; `test_i0203` 37/40 dans le projet (échecs connus : T-DEM-13, D-31 ; T-DEM-09 sur 72 jours, D-30).
- D-29 A : intervention courte et séparée, avant I-02-05, pour rendre le chargement déterministe (grilles d'effets recalculées depuis les seules données sauvegardées).
- D-30 A : T-DEM-09 sur 72 jours en échec connu jusqu'à I-09-02 (équilibrage).
- D-31 A et D-32 A : intervention dédiée, avant I-02-05 : traitement démographique du jour découpé en 4 tranches (05_01 §F.4), et jour de traitement régulier pour les personnes qui changent de ménage.
- Étiquette `I-02-04`.
- Prochaines interventions, à lancer sur demande : l'intervention D-29 (chargement déterministe), puis l'intervention D-31/D-32 (démographie en tranches), puis I-02-05.

### I-02-04b — Chargement déterministe (D-29 A) — audit fait, décisions en attente

Lancée le 13 déc. (« vasy, lance l'audit du chargement déterministe »). Point de restauration `avant-I-02-04b` (commit 1b5bb7c). Nom provisoire, que le propriétaire peut changer. Rapport : `rapports/I-02-04b_RAPPORT.md` ; journaux : `rapports/journaux_I-02-04b/audit/`. Aucun code du jeu modifié.

Mesures (arbre en pause) : deux processus neufs, identiques ; second chargement dans le même processus, identique aux jours 0 et 1 puis 1 340 écarts au jour +2 ; même schéma après une autre ville.

Causes : au chargement, les effets sont calculés avant les statistiques et lisent `_housing`, `_unemployment` et `_sick_avg` de la partie d'avant ; `_q_relief` n'est ni sauvegardé ni remis à zéro ; jour d'horloge non relu au chargement (T-INT-09 joue 29 jours au lieu de 30) ; petits restes (`_day_work_due`, `_dispatch._next`, `_hour`).

Essai E2 dans une copie : remise à zéro de 3 valeurs dérivées, puis statistiques, effets, statistiques. Chargement identique dans les 3 cas mesurés, sauf l'heure d'une ligne du journal des missions (`_hour`).

**En attente (rapport §7) :**
- **D-33** : correction du chargement (A : essai E2) ;
- **D-34** : `_q_relief` remis à zéro (A) ou sauvegardé (B) ;
- **D-35** : jour de l'horloge relu au chargement (A) ;
- **D-36** : `_day_work_due`, `_dispatch._next` remis à zéro, `_hour` recalculé (A) ;
- **D-37** : nouveau test `test_i0204b`, arbre en pause (A) ;
- **D-38** : « continuer » et « recharger » ne donnent pas la même suite, car effets et trafic avancent à chaque image ; constat pour le lot L6 (A).

Audit validé le 13 déc. (« Je valide l'audit, options A pour D-33 à D-38 »). Réalisation : D-33 à D-37 faites dans le jeu, nouveau `test_i0204b` (8 contrôles).

Premier passage : 7/8. Le chargement après une autre ville diffère sur le trajet moyen. Les effets calculés au chargement lisent la vitesse du trafic de la ville d'avant ; le nouveau réseau n'est appliqué qu'à l'image suivante.

D-39 A retenue (« Je prends la vitesse par défaut pour D-39 ») : vitesse par défaut pendant les effets du chargement.

Résultats (rapport §12) :
- `test_i0204b` : 8/8 sur 4 passages ;
- contre-épreuve : 4 défauts repérés (5, 2, 4 et 1 échec) ;
- série identique à celle d'I-02-04 : tout vert sauf `test_i0203` 37/40, échecs connus D-30 et D-31 ;
- T-INT-09 : IDENTIQUES, sur 30 jours joués au lieu de 29 ;
- fenêtre 9/9 et 7/7 ; `test_input` 38/38 ; contrôle du code 13 règles, 0 échec.

I-02-04b validée le 13 déc. par le propriétaire (« validez I-02-04b ? pose l'étiquette I-02-04b et  lancer l'intervention D-31/D-32 (démographie en 4 tranches). »). Étiquette `I-02-04b`. Ensuite : l'intervention D-31/D-32 (démographie en 4 tranches), lancée à la même demande, puis I-02-05.

### I-02-04c — Démographie en 4 tranches (D-31 A, D-32 A) — validée

Lancée le 13 déc. avec la validation d'I-02-04b. Point de restauration `avant-I-02-04c` (commit ea82598). Nom provisoire, que le propriétaire peut changer. Rapport : `rapports/I-02-04c_RAPPORT.md` ; journaux : `rapports/journaux_I-02-04c/audit/`. Aucun code du jeu modifié.

Mesures (copie, 4 000 personnes ramenées à 10 000) :
- traitement du jour : 19,4 ms, réparti sur tous les postes ;
- découpage en une étape « relevé » et 4 tranches : environ 3 à 3,5 ms par étape ; résultats identiques au code actuel sur 30 jours ;
- la tranche 1 était plus lourde à cause du relevé des logements, déclaré périmé chaque jour par `citizens.on_day` ; il est déplacé dans l'étape « relevé » ;
- identifiant du même tiers pour un ménage né d'un autre : 173 intervalles irréguliers au lieu de 562 ;
- pic de 42 ms de l'étape « missions » en jeu, antérieur et hors démographie.

Audit validé le 13 déc. : « Je valide l'audit, options A pour D-40 à D-43 ».

Réalisation (rapport §9 à §13) :
- D-40 A (commit e4a9eea) : étapes « démographie : relevé » puis « démographie 1/4 » à « 4/4 », priorité 40 ; `on_part(q)` dans `demography.gd`, `refresh_homes()` dans `citizens.gd`. T-INT-09 identique au code d'avant ;
- D-41 A (commit 77b5f86) : `households.add(…, tier, tiers)` ; `_detach` et `new_household_for` demandent le tiers d'origine ;
- D-42 A : contrôle dans le nouveau `test_i0204c` (15/15 sur 2 passages ; contre-épreuve à 5 défauts, tous repérés) ;
- D-43 A : constat « missions » 42 ms, pour I-09-03.

Série : vert, sauf `test_i0102` 11/15 (liste des étapes du jour, non prévu par l'audit → D-44) et `test_i0203` 38/40 (échecs connus T-DEM-13 et natalité de T-DEM-09). T-INT-09 IDENTIQUES ; fenêtre 9/9 et 7/7 ; `test_input` 38/38 ; contrôle du code 0 échec. En jeu à ×8, plus longue étape de démographie 7,05 → 2,1 ms. T-DEM-13 avant/après (2 passages chacun) : 17,45 et 16,76 ms contre 21,71 et 17,89 ms, écart dans la variation d'un passage à l'autre.

**Validée le 13 déc.** : « Validez I-02-04c, option A pour D-44 ? ». D-44 A appliquée à `test_i0102` (les 5 étapes dans la liste de l'ordre quotidien) : 15/15 dans le projet, T-PERF-02 5,74 ms. Étiquette `I-02-04c`.

Restent ouverts : T-DEM-13 (D-21 A, I-09-03), T-DEM-09 (D-30), pic « missions » (D-43 A, I-09-03), marge du contrôle de 6 ms (D-42). Suite : I-02-05 (arrivées et départs par ménage), dernière intervention du lot L2, seulement sur demande.

## I-02-05 — Arrivées et départs par ménage

Lancé le 13 déc. : « lance l'audit d'I-02-05 (arrivées et départs par ménage) ». Point de restauration `avant-I-02-05` (commit f207e64). Rapport : `rapports/I-02-05_RAPPORT.md` ; journaux : `rapports/journaux_I-02-05/audit/`. Aucun code du jeu modifié.

Mesures (copie, ville de référence de 9 060 places, 60 jours à ×8) :
- code actuel : formule d'arrivée de la révision 17 ; plein vers le jour 43 ; 9 070 habitants au jour 60 ; aucun retrait au hasard ni départ pour taux d'effort ;
- 05_01 §C.7 au mot près : 2 217 habitants au jour 60 (−76 %) ; le départ pour insatisfaction vide la ville (43 % des ménages dans un bâtiment sous 0,25) ;
- assiette « logements », 120 ménages par jour au plus, sans dépasser les libres, sans insatisfaction : 8 954 au jour 60 (−1,3 %) ;
- étape « arrivées » d'un seul tenant : 14,5 ms ;
- départs pour chômage (9 bâtiments d'emploi sur 10 fermés) : 14 à 15 par jour, plafond de 2 % par année de vie atteint presque chaque jour.

En attente : D-45 (nombre d'arrivées), D-46 (étapes « arrivées »), D-47 (départs pour chômage), D-48 (insatisfaction), D-49 (demande d'installation), D-50 (retrait au hasard, événements par ménage), D-51 (`test_i0102`, accord du propriétaire).

Audit validé le 15 déc. avec les recommandations (« Validez avec t recomandation ») : D-45 A à D-51 A. Réalisation (commit 308bda6, puis dabf6b7 pour la sonde) : 4 étapes « arrivées » (priorité 45) ; nombre du jour = places ÷ 2,24 × 0,04 × attractivité, 120 au plus, sans dépasser les logements libres ; départs pour chômage de longue durée dans la démographie (probabilité 0,25, plafond 2 % par année de vie, générateur « migrations ») ; retrait au hasard supprimé ; un « arrivee » et un « depart » par ménage avec motif ; évacuation avec cause ; `test_i0102` adapté (D-51 A). Nouveau `test_i0205` : 30/30 ; contre-épreuve : 5 défauts repérés. Trois correctifs trouvés par la série : attractivité lue au moment des arrivées, plafond calculé au premier ménage concerné, statistiques refaites aux étapes « arrivées 1/4 » et « 4/4 ».

Série : vert sauf `test_i0105` (mémoire du bus de 256 → D-52), « deux chargements » de `test_i0203` et `test_i0204` (satisfaction recalculée en temps réel → D-53), T-DEM-16 de `test_i0203` (petite ville à 1 521 habitants → D-54), et échecs connus T-DEM-13 et T-DEM-09. T-INT-09 IDENTIQUES ; fenêtre 9/9 et 7/7 ; contrôle du code 0 échec ; `test_input` : plantage connu, aussi avec le code d'avant. Garde-fou de croissance : 8 982 habitants au jour 51 à ×20 (borne basse 7 710) ; ×40 : 8 525 au jour 41.

Sonde de croissance : options `--vitesse` (×10, ×20, ×40, pour les essais seulement, le jeu n'est pas modifié) et `--minutes`. Le propriétaire a demandé ces vitesses « juste pour les tests » (pas de bouton dans le jeu).

Le propriétaire a envoyé « ○ » (validation de l'intervention) le 15 déc. En attente : options de D-52 (mémoire du bus), D-53 (deux chargements), D-54 (petite ville de T-DEM-16). Ensuite : appliquer, relancer la série, étiquette `I-02-05`, rapport du lot L2.

Le propriétaire a répondu « ● » le 15 déc. : D-52 A (`GARDE` 256 → 4 096), D-53 A (deux chargements joués arbre en pause dans `test_i0203` et `test_i0204`), D-54 A (`attract_force = 0` pour la petite ville de T-DEM-16). Appliqués ; série finale en cours (`journaux_I-02-05/decisions/`, `serie_finale/`).

Série finale : `test_i0203` s'arrête à T-DEM-01 (naissance forcée) : les arrivées remplissent l'immeuble du couple pendant les 3 jours, et une naissance demande une place libre (`demography.gd:935`). Cause de l'échec « non établie » de la série 2 trouvée. Le propriétaire a choisi le 15 déc. **D-55 A** : dans `test_i0203`, arrivées coupées (`attract_force = 0`) pendant la naissance forcée, remises ensuite ; à appliquer après la fin de la série, puis `test_i0203` relancé seul.

Proposition du 15 déc. (regrouper les 28 tests ou ajouter un tableau d'analyse des résultats) : le propriétaire a choisi **C**, rien ne change.

Fin de série (15 déc.) : à la demande du propriétaire, `test_i0111_fenetre` à ×1 arrêté pour un essai à ×40 (option `--vitesse` ajoutée au test, ×1 par défaut, accord du propriétaire). Les derniers essais (×40 presque fini, sans échec jusque-là ; fenêtre sous écran virtuel ; `test_input` ; contrôle du code ; `test_i0203` après D-55) ont été arrêtés depuis l'application : **le propriétaire les fait sur son PC**. D-55 A appliquée à `test_i0203`, pas encore relancée. Nouveau menu des tests pour Windows : `MENU_TESTS.bat` → `outils/menu_tests.ps1` (essayé ici avec PowerShell 7 pour Linux : syntaxe juste, `test_i0101` 10/10, journal et résumé écrits ; jamais lancé sous Windows). `sonde_croissance.gd` copiée dans `outils/tests/`. Archive remise : `CITE-L2-I-02-05.zip` (pas l'archive du lot : L2 pas encore validé). Étiquette `I-02-05` après les résultats du PC.

**Lot L2 terminé et validé le 15 déc. 2026** (« validation du lot 2 OK »), avant les derniers tests à faire sur le PC du propriétaire (rapport du lot, §7). Rapport : `rapports/L2_RAPPORT_DE_LOT.md`. Étiquettes `I-02-05` et `L2`. Archive `CITE-L2.zip` (décision P9-D2, tirée de l'étiquette `L2`, commit 54d410b) : 50,5 Mo, 1 941 fichiers, contrôle d'intégrité sans erreur, SHA-256 `6e6ccd1c7671b7b34ba9834b235cd4c5d387263043ee48e4c94d148531a3fa9e`.

Prochaine action : lot L3 (économie), audit d'I-03-01 (entreprises et postes par niveau), seulement sur demande. Points à décider quand le propriétaire le souhaite : tests devenus peu pertinents (rapport du lot L2, §7).

## Lot L3 — Économie et emploi (en un bloc)

Demande du propriétaire, 15 déc. : « fait le lot 3 en un blok puis fait les testes adéquats une fois le lot fini ». Règles du bloc, choisies par le propriétaire le 15 déc. :
- décisions en cours de bloc : je prends l'option que je recommande, notée (D-56, D-57…) avec sa raison, listée dans le rapport du lot ;
- tests existants : adaptés seulement là où la feuille de route le prévoit, avec justification écrite et différentiel gardé ;
- pas de test entre les interventions : la série complète une seule fois, à la fin du lot.
Points de restauration : `avant-L3` (commit 7c4a71d) et `avant-I-03-0x` avant chaque intervention.

Bloc fait (16 déc.) : I-03-01 à I-03-05, étiquettes `I-03-01` à `I-03-05` ; corrections de fin de lot D-87 A à D-90 A (commit 4e621d5, étiquette `avant-serie-L3`). Décisions : `rapports/L3_DECISIONS.md`. Série finale sur code figé : journaux `rapports/journaux_L3/serie/`, résumé dans `rapports/L3_RAPPORT_DE_LOT.md` §4. Aucun défaut du code trouvé ; 6 tests existants échouent sur des hypothèses que le lot a rendues fausses (`test_i0105`, `test_i0201`, `test_i0203`, `test_i0204`, `test_i0205`, `test_menages`). Fin de journée doublée en régime établi (41 à 43 ms).

Après la série : `test_i0302` (D-91 A), `test_i0304` et `test_menages` (T-ECO-16) corrigés et relancés un par un : 13/13, 12/12, 20/20 (`rapports/journaux_L3/relance/`). Points à confirmer par le propriétaire : D-84 A, D-90 A, D-91 A ; adaptations de `test_i0105`, `test_i0201`, `test_i0203`, `test_i0204`, `test_i0205` ; intervention d'optimisation de la fin de journée. Lot L3 **pas encore validé**. Point de reprise : étiquette `avant-correctifs-tests-L3` (commit 2e7477d).

**Lot L3 validé le 16 déc. 2026 par le propriétaire avec mes recommandations (« ● »)**, avec la consigne de ne pas relancer les tests ici : il les fait sur son PC (`MENU_TESTS.bat`, nouveau choix « L » : 12 tests ; série complète : 33 tests). D-84 A, D-90 A, D-91 A confirmés. `test_i0105`, `test_i0201`, `test_i0205` adaptés (syntaxe contrôlée, non exécutés ici). `test_i0203` et `test_i0204` : la recommandation (plafond d'agents plus bas) ne marche pas (sonde : 2 à 5 ménages pondérés) ; pas d'adaptation, **nouvelle option à décider**. Étiquette `L3`, archive `CITE-L3.zip` (empreinte ci-dessous).

Prochaine action : intervention d'optimisation de la fin de journée (41 à 43 ms, économie 17 ms, ménages 16 ms), avant le lot L4, seulement sur demande ; décision ouverte sur `test_i0203` et `test_i0204`.


Archive `CITE-L3.zip` (décision P9-D2, tirée de l'étiquette `L3`, commit c49e51a) : 53,2 Mo, 2 045 fichiers, contrôle d'intégrité sans erreur, SHA-256 `c420322a652083b695cec82e17ab63abec908dde22c8df780714f23a4486f933`.

16 déc. : option A choisie par le propriétaire pour `test_i0203` et `test_i0204` (ménages pondérés fabriqués par le test comme la fusion du jeu ; sonde : 19 pondérés, population inchangée), appliquée sans exécuter les tests. Étiquette `L3b`, archive `CITE-L3b.zip` (remplace `CITE-L3.zip` pour les tests sur le PC).

Archive `CITE-L3b.zip` (étiquette `L3b`, commit 209cde0) : 53,2 Mo, 2 047 fichiers, contrôle d'intégrité sans erreur, SHA-256 `196cb55b29e1c0f3c2cfbe16538fb6ce19743d764beb4e5a40f538b6ca2c8534`.

16 déc. : série complète du PC du propriétaire reçue (`rapports/journaux_L3/pc_proprietaire_serie/`). Défaut trouvé : les postes ouverts des entreprises ne sont pas sauvegardés, ils sont recalculés au chargement d'après l'état du moment (`test_i0301` T-ECO-13) ; risque d'INV-03 faux après des licenciements plafonnés. Correctif proposé, pas appliqué (lot validé : accord du propriétaire nécessaire). Autres échecs du PC : à étudier (villes construites en temps réel, D-53).

## Lot L4 — Logement (en un bloc)

Demandé le 16 déc. (« de la même manière que le lot 3 fait le lot 4 ») : décisions selon ma recommandation (D-92 A à D-126 A, `rapports/L4_DECISIONS.md`), tests existants adaptés seulement selon T-LOG-14 (`test_phase2`), série à la fin. Points de restauration : `avant-L4` (commit dd71323) et `avant-I-04-0x`. Interventions I-04-01 à I-04-04 (étiquettes `I-04-01` à `I-04-04`). Première série (code d635b4d, `avant-serie-L4`) : 16 tests avec échecs ; corrections I-04-05 (D-122 A à D-126 A, commit f1788bf, étiquette `I-04-05`). Seconde série (code f1788bf, `avant-serie2-L4`) **arrêtée par le propriétaire après 34 tests sur 37** (`test_phase3b`, `test_phase45`, `test_audit` non lancés) : 22 sans échec ; échecs détaillés dans `rapports/L4_RAPPORT_DE_LOT.md` §4. Menu des tests : choix « M » (17 tests du lot L4), série complète 37 tests. Archive de travail `CITE-L4-tests.zip` remise pour les tests sur le PC (pas l'archive du lot).

Ouvert : `test_i0402` T-LOG-01 (défaut du test) ; `test_i0204b` (état non remis à zéro au chargement, défaut probable du lot, cause à trouver) ; décision I-04-06 (capacité, fusion des ménages) ; I-03-06 ; corrections proposées de tests existants hors T-LOG-14 (non appliquées). Lot L4 **pas encore validé**.

**Lot L4 validé le 16 déc. 2026 par le propriétaire « tel quel »** (avec mes recommandations ; points ouverts repris au début du lot 5+). Étiquette `L4`, archive `CITE-L4.zip` (empreinte ci-dessous).

## Lot 5+ — Services, mobilité, social et environnement, gouvernance, stabilisation (en un bloc)

Demandé le 16 déc. : « regroupe les lots 5, 6, 7, 8, 9 pour en faire un seul, le lot 5+, et de la même manière que le lot 4 fait le lot 5+ ». Choix du propriétaire (16 déc.) : L4 validé tel quel, ses points ouverts traités au début du bloc ; I-09-03 et I-09-04 préparés ici, mesure finale sur son PC ; **tests existants hors de la liste de la feuille de route : adaptation autorisée, avec justification et différentiel**. Décisions numérotées à partir de D-127, dans `rapports/L5P_DECISIONS.md`. Une série complète à la fin du bloc. I-03-06 reste en attente d'accord.

Archive `CITE-L4.zip` (décision P9-D2, tirée de l'étiquette `L4`, commit d4c03a6) : 53,6 Mo, 2 176 fichiers, contrôle d'intégrité sans erreur, SHA-256 `fd9e83a99e9726635f5bff5c6c608f03ed13d7efefea56360f153c0d4c6ee663`.

### Avancement du lot 5+ (19 déc. 2026)

| Intervention | Commit | Étiquette | Test (passé ici) |
|---|---|---|---|
| I-05-00 à I-05-05 | jusqu'à cbf6484 | `I-05-05` | `test_i0501` à `test_i0505` |
| I-06-01 Voitures des ménages, choix du mode | 40b6d09 | `I-06-01` | `test_i0601` 13/13 |
| I-06-02 Lignes de bus | a976cae | `I-06-02` | `test_i0602` 16/16 |
| I-06-03 Congestion, cases bloquées, santé et démarches, accessibilité | 1373be5 | `I-06-03` | `test_i0603` 19/19 |
| I-06-04 Logistique reliée aux stocks | cdd3cf1 | `I-06-04` | `test_i0604` 16/16 |
| I-07-01 Satisfaction en sept dimensions | 7a4f086 | `I-07-01` | `test_i0701` 14/14 |
| I-07-02 Liens, préférences, plaintes, tensions | 558ee3d | `I-07-02` | `test_i0702` 20/20 |
| I-07-03 Bibliothèque, salle des fêtes, maison des associations | f0a7396 | `I-07-03` | `test_i0703` 18/18 |
| I-07-04 Climat simulé (A7) | 27e46c9 | `I-07-04` | `test_i0704` 22/22 |
| I-07-05 Air persistant, bruit, sols, eau, stress | b4b1ec2 | `I-07-05` | `test_i0705` 28/28 |
| I-07-06 Épisodes extrêmes, îlot de chaleur, exposition | c185c8c | `I-07-06` | `test_i0706` 21/21 |
| I-08-01 Budget en sections, tranches, fiscalité différée | a034a0d | `I-08-01` | `test_i0801` 30/30 |
| I-08-02 Politiques municipales et dilemmes | 6f9f990 | `I-08-02` | `test_i0802` 35/35 |
| I-08-03 Administration, opinion, crises, tutelle, fin de partie | f63131b | `I-08-03` | `test_i0803` 38/38 |
| I-08-04 Vie politique et élections | 932189a | `I-08-04` | `test_i0804` 26/26 |
| I-09-01 Rattrapage d'absence | 209a833 | `I-09-01` | `test_i0901` 16/16 |
| I-09-02 Stabilisation, simulation longue | 8538ccd | `I-09-02` | `test_v11_simulation` 4/4, `test_v11_endurance` 1/1, `test_i0111` 25/25 |
| I-09-03 Performances (outil, mesure sur le PC) | a68567f | `I-09-03` | `test_perf` 4/7 ici, indicatif |
| I-09-04 Version candidate (menu, documentation) | 9e6f18f | `I-09-04` | série finale du bloc |
| Série finale du lot 5+, tests adaptés, rapport de lot | d3050ce | — | 45/57 sans échec ; adaptés D-280 à D-284 ; régression `test_i0204` (I-06-01) |
| I-09-05 Correction de `test_i0204` (tests seulement, D-285, D-286) | (ce commit) | `I-09-05` | `test_i0204` 30/30 ×3, `test_i0203` 38/41 |

Suivant : validation du lot 5+ par le propriétaire. Série N du PC reçue (19 déc., 19 h 11, journaux `rapports/journaux_L5P/pc_2026-12-19_1911/`) ; mesure P à recevoir. Proposé : `test_i0804` et `test_i0706` imposent les réglages par défaut (ils lisent les réglages du joueur). I-03-06 toujours non approuvé. À la validation : étiquette `L5P`, archive `CITE-L5P.zip` et son empreinte ici.

Outils hors jeu (19 déc., demande du propriétaire) : scripts Blender `outils/blender/` (bâtiments de zone, services, véhicules, passants, mobilier ; .glb LOD0 et LOD1, catalogue, aperçus). Non branchés dans le jeu : intervention à décider. Version 2 (19 déc., « plus réaliste ») : textures procédurales (couleur + normales, `textures.py`), façades en épaisseur, toits à pignons et gouttières, carrosseries lissées, passants en marche, arbres en touffes ; export .gltf + textures partagées (option --format glb). Tag `outils-blender-2` (repli : `avant-outils-blender-2`). Version 3 (19 déc., points 1 et 2 : matière et bâtiments) : images ORM (occlusion, rugosité, métal), usure (coulures, salissure, mousse, rouille), teinte par bâtiment en couleurs de sommet, intérieurs derrière les vitres (atlas), soupiraux, climatiseurs, paraboles, lucarnes, cheminées, panneaux solaires, comble mansardé, 3 styles d'immeuble récent ; option --textures-hd ; script d'import Godot `import_cite.gd`. Tag `outils-blender-3` (repli : `avant-outils-blender-3`). Option --textures-externes (19 déc.) : photos de matériaux téléchargées par le propriétaire (dossier `textures_externes`, un sous-dossier par matériau, normales/occlusion/rugosité calculées si absentes, usure par-dessus sauf --sans-usure), testée avec sa brique Poly Haven, puis avec 11 textures Poly Haven (brique, tuiles, pierre de taille, asphalte, enduit, béton, pavés, bois, tôle ; gravier écarté car en conflit avec asphalte sur les toits-terrasses, slate_floor écarté car c'est un dallage de sol, pas une ardoise de toit). Les paquets Poly Haven « .blend » extraits sont reconnus à leur nom de dossier (images cherchées dans textures/, EXR lus). Repli : `avant-textures-polyhaven`. Tag `outils-blender-3b` (repli : `avant-textures-externes`). Essai sur le PC du propriétaire (20 déc.) : 160 modèles, 10 dossiers Poly Haven utilisés, gravel et slate_floor écartés comme prévu.

Correctif de rendu (20 déc., demande du propriétaire d'après sa vidéo et ses captures) : (1) pictogrammes d'alerte : caméra basse (< 40 m), cachés derrière les murs et limités à 120 m (portée = 4 × hauteur + 100 m) ; la ligne de points roses à l'horizon venait des alertes lointaines dessinées par-dessus tout ; (2) serres abîmées : un carreau entier (2 × 1,6 m) cassé au lieu du bruit noir et cyan de 17 cm ; (3) grange : bois répété tous les 3 m (au lieu de 1,5 m), relief à 30 %. Captures avant/après faites ici (Godot sans écran). Contrôle du code : C-14 en échec avant et après (dispatch.gd:233, `set_hurt`, préexistant, non traité). `test_ui_rapide` interrompu, non relancé. Mesure sur le PC à faire par le propriétaire. Repli : `avant-correctif-rendu`.

Taille de carte et planète (20 déc., demande du propriétaire « ● fait les étapes 1 et 2 ») : branche `taille-carte`, point de restauration `avant-taille-carte` (bdb32d2) puis `avant-zoom-taille`. Étape 1 : à la nouvelle partie, choix « Taille de la carte » 64 (768 m, par défaut), 96 (1,15 km) ou 128 (1,54 km) ; `N` devient une variable (`MAP_SIZES`), toutes les grilles sont réallouées (`_alloc_grids`, environnement, piétons, trafic via `_pending_grid`) ; la sauvegarde écrit `map_n` seulement si N ≠ 64 (les sauvegardes en 64 restent identiques) ; recul maximal de la caméra proportionnel (`_dist_max()` : 900 m en 64, 1 800 m en 128). Vérifié ici : sondes 64/96/128 sans erreur (128 : ville automatique 2 918 bâtiments, environ 0,5 à 0,9 s par jour simulé contre 0,26 s en 64, sans carte graphique), rechargement à la bonne taille ; journal 30 jours et budget 62 jours identiques à l'octet avec main ; `test_i0108` 35/35, `test_i0111` 25/25, `test_etat` 10/10, `test_compat` réussi. Série complète et mesure de fluidité en 128 sur le PC non faites. Étape 2 : note de conception `10_PLANETE_ZOOM_CONTINU.md` (planète en cube-sphère découpée en carrés de ville, zoom continu, génération, simulation à plusieurs vitesses, décisions à prendre : taille de planète recommandée L 5 à 8). Rien n'est fusionné dans main : à valider par le propriétaire.

Planète, étape 3 (20 déc., demande du propriétaire « Je veut une planette ») : branche `planete` (partie de `taille-carte`), point de restauration `avant-planete`. Prototype `bench/planete/` séparé de la simulation, ouvert par le bouton « Planète (prototype) » du menu principal (Échap : retour au menu). Planète tirée de la graine, niveau L entre 5 et 8 (recommandation de la note : rayon 31 à 250 km, 6 144 à 393 216 carrés de ville) ; cube gonflé à angle égal, arbre en quatre de tuiles 16 × 16, zoom continu de l'orbite jusqu'à 2 m du sol, niveau le plus fin L + 3 (mailles de 12 m = une case) ; grille des carrés de ville puis des cases qui apparaissent avec le zoom ; carré survolé et carré choisi au clic (la fondation d'une ville est l'étape 4) ; N : nouvelle planète. Vérifié ici : `test_planete` 22/22 et contre-épreuve, aller-retour du menu sans erreur, captures. Non fait : mesure sur le PC (jusqu'à 743 tuiles affichées au sol sur une planète de niveau 8), `menu_tests.ps1` non modifié (le test n'y figure pas encore). Étape 4 (raccord à une partie CITÉ) non commencée : à valider.

Planète, étape 4 (20 déc., demande du propriétaire « fait l'étape 4 : fonder une ville sur la planète ») : branche `planete`, point de restauration `avant-fonder-ville` (b888a82). Dans la planète, un clic sur un carré ouvre un panneau (biome, altitude, parts constructible / eau / relief, taille 768 m, 1,15 km ou 1,54 km) et le bouton « Fonder une ville ici ». Le jeu démarre alors une partie de type « Planète » (`MAP_PLANETE` = 6, absent de la liste des cartes du menu) : chaque case prend l'altitude du point correspondant de la planète à l'échelle réelle (la carte est au centre du carré, la marge déborde sur les voisins) ; mer = eau, plus de 14 m au-dessus de la base du carré = relief [PI] ; la rangée du milieu reste plate pour la première route. Sauvegarde : clé facultative `planete` (graine, niveau, face, x, y), vérifiée au chargement (fausse → plaine). Les autres cartes ne changent pas (journal et budget identiques à main). Vérifié ici : `test_fonder` 23/23 et contre-épreuve, parcours complet, tests de sauvegarde, `test_planete`. Non repris de la planète : couleur du biome (le sol garde l'aspect du jeu), rivières. Constat d'environnement : sous écran virtuel, le jeu au repos sur le menu principal plante (aussi sur main) ; sans effet connu sur le PC. Suivant possible : étape 5 (plusieurs villes, retour à la planète). À valider.

Planète, étape 5 (20 déc., demande du propriétaire « fait l'étape 5 : plusieurs villes et retour à la planète ») : branche `planete`, point de restauration `avant-plusieurs-villes` (18c52a7). Module `bench/planete/planete_registre.gd` : un dossier par planète `user://planetes/p<graine>_n<niveau>/`, fiche `planete.json` (résumé de chaque ville) écrite par fichier temporaire puis renommage, et un fichier de partie par ville `ville_<face>_<x>_<y>.json` (format de sauvegarde habituel, emplacement interne `SLOT_PLANETE` = 103, jamais montré dans la liste des emplacements). La ville est enregistrée dès sa fondation ; pause → « Retour à la planète » (visible seulement pour une ville de planète) : la ville est enregistrée, son résumé mis à jour, la planète rouverte sur son carré ; si l'enregistrement échoue, on reste dans la ville. Sur la planète : villes bordées d'orange, résumé (population, trésorerie, date, temps écoulé et jours qui seront rattrapés), « Entrer dans la ville » (chargement puis rattrapage d'absence I-09-01), Tab = ville suivante ; le bouton « Planète » du menu rouvre la dernière planète où une ville existe. Fiche illisible → aucune ville, sans plantage ; fichier de ville disparu → carré libre. Vérifié ici : `test_villes` 25/25 et contre-épreuve, non-régression (journal et budget identiques à main, tests de sauvegarde, `test_fonder`, `test_planete`). Non fait : villes hors de vue simulées pendant qu'on en joue une autre (rattrapage seulement à l'entrée, 30 jours au plus), échanges entre villes (étape 6), mesure sur le PC. À valider.

Planète, validation (20 déc., réponse du propriétaire « Oui » puis « ● marque les étapes 3, 4 et 5 comme validées ») : étapes 3 (prototype de planète), 4 (fonder une ville) et 5 (plusieurs villes, retour à la planète) validées par le propriétaire ; branche `planete` envoyée sur GitHub (a2cc88a). Point de restauration `avant-validation-planete`. Restent non faits : mesure de fluidité sur le PC, ajout de `test_planete`, `test_fonder` et `test_villes` à `menu_tests.ps1`. Rien n'est fusionné dans main.

Taille de carte, validation (20 déc., réponse du propriétaire « oui envoie sur GitHub et valide l'étape 1 ») : étape 1 (taille de carte 64, 96 ou 128) validée par le propriétaire. Point de restauration `avant-validation-taille`. Reste non faite : mesure de fluidité en 128 sur le PC. Rien n'est fusionné dans main.

Planète, étape 6 (20 déc., demande du propriétaire « fait l'étape 6 : échanges entre les villes » ; choix : route payante, biens + nourriture + électricité/eau, migrations simples) : branche `planete`, point de restauration `avant-echanges-villes` (141215f). Module `bench/planete/planete_echanges.gd` ; fiche de la planète enrichie de `routes` et `attente` (crédits, ménages, coûts de route par ville) ; résumé de chaque ville enrichi de `echanges` (biens et nourriture en trop, électricité et eau libres, emplois libres) et `commerce_villes`. Sur la planète : « Relier à une autre ville », proposition (distance, coût, trésorerie) puis « Construire la route » ; routes dessinées. En jeu (seulement pour une ville de planète reliée) : achats de biens et de nourriture aux villes reliées avant l'extérieur, électricité et eau reçues sur le réseau principal, payées à l'unité consommée, ligne « commerce_villes » au grand livre et dans la Gestion ; une part des ménages qui partent (chômage, loyer) est promise à une ville reliée. À l'ouverture d'une ville : crédits encaissés, coûts de route prélevés (« travaux »), ménages accueillis (100 au plus), bandeau « Depuis votre départ… ». Vérifié ici : `test_echanges` 43/43 et contre-épreuve, journal 30 jours et budget 62 jours identiques à l'octet avec main, tests de sauvegarde, `test_villes`, `test_fonder`, `test_planete`, captures. Non fait : mesure sur le PC, `menu_tests.ps1` (quatre tests de la planète à ajouter). À valider.

Planète, étape 6, validation (20 déc., réponse du propriétaire « oui je valide l'étape 6 ») : étape 6 (routes et échanges entre villes) validée par le propriétaire ; branche `planete` envoyée sur GitHub (30e1952). Point de restauration `avant-validation-echanges`. Restent non faits : mesure sur le PC, ajout des quatre tests de la planète à `menu_tests.ps1`. Rien n'est fusionné dans main.

Fusion et menu des tests (20 déc., demandes du propriétaire « ● fusionne planete dans main et envoie sur GitHub » puis « ● ajoute les quatre tests au menu de tests ») : `main` avancé en avance rapide jusqu'à `planete` (24a6b45, point de restauration `avant-fusion-planete` = bdb32d2), les deux branches envoyées sur GitHub. `outils/menu_tests.ps1` (point de restauration `avant-menu-planete`) : `test_planete`, `test_fonder`, `test_villes` et `test_echanges` ajoutés à la série complète (63 tests) et nouveau choix « T » (les quatre seuls) ; fichier gardé en UTF-8 avec BOM et fins de ligne CRLF. Non vérifié ici : exécution du menu (pas de PowerShell dans le conteneur) ; à essayer sur le PC.

Système planétaire (22 déc., demande du propriétaire « il faut créer un système planétaire complet » ; choix : zoom continu de l'espace au sol, villes sur rocheuses et lunes, échelle resserrée, ceinture + anneaux + comètes + ciel étoilé) : branche `systeme`, point de restauration `avant-systeme` (70e0ddc). Module `bench/planete/systeme_gen.gd`, genres de corps dans `planete_gen.gd`, vue du système dans `planete.gd` ; adresse d'une ville enrichie de `genre` et `systeme` (valeurs par défaut pour les anciennes parties). `test_systeme` 54/54 ; détails au §11 de `10_PLANETE_ZOOM_CONTINU.md`. À valider par le propriétaire. Restent : mesure de fluidité sur le PC, ajout de `test_systeme` à `menu_tests.ps1`, fusion dans `main`.

Système planétaire, validation et fusion (22 déc., réponse du propriétaire « ● valide le système planétaire et fusionne systeme dans main ») : système planétaire validé ; `main` avancé en avance rapide jusqu'à `systeme` (points de restauration `avant-validation-systeme` = e585b3f, `avant-fusion-systeme` = 70e0ddc). Restent : mesure de fluidité sur le PC, ajout de `test_systeme` à `menu_tests.ps1`.

Menu des tests, système planétaire (22 déc., demande du propriétaire « ● ajoute test_systeme au menu de tests ») : `test_systeme` ajouté à la série complète (64 tests) et au choix T (5 tests) de `outils/menu_tests.ps1` ; point de restauration `avant-menu-systeme` (16721d5). Menu non lancé ici (pas de PowerShell) : à essayer sur le PC. Durées affichées estimées.

Mode « Système solaire » (22 déc., demande du propriétaire « tu pourrais faire un mode système solaire » ; choix : vrais continents, échelle réduite avec ordre respecté, villes sur tous les corps solides) : branche `solaire`, point de restauration `avant-solaire` (23b616f). Corps dans `systeme_gen.gd` (`_solaire`), surfaces dans `planete_gen.gd` (`SOLAIRES`), côtes réelles `terre_cotes.bin` (Natural Earth, domaine public), bouton du menu principal, `test_solaire` 30/30 ajouté au menu de tests (65 tests, choix T : 6). Détails au §12 de `10_PLANETE_ZOOM_CONTINU.md`. À valider par le propriétaire ; non fusionné.

Mode « Système solaire », validation et fusion (22 déc., réponse du propriétaire « ● valide le mode système solaire et fusionne solaire dans main ») : mode validé ; `main` avancé en avance rapide jusqu'à `solaire` (points de restauration `avant-validation-solaire` = 213f9a5, `avant-fusion-solaire` = 23b616f). Restent : mesure de fluidité et menu de tests à essayer sur le PC.

Date réelle et rotation du système solaire (22 déc., demande du propriétaire « il faut régler ce problème : les planètes ne sont pas à leur position réelle du jour et ne tournent pas sur elles-mêmes ») : branche `ephemerides`, point de restauration `avant-ephemerides` (d7ea9e5). Calculs dans `bench/planete/ephemerides.gd`, repère de la scène attaché au corps au premier plan dans `planete.gd`, `test_solaire` 46/46. Détails au §13 de `10_PLANETE_ZOOM_CONTINU.md`. À valider ; non fusionné, non envoyé.

Double chargement de la planète à la ville (22 déc., signalé par le propriétaire) : le jeu préparait la carte du menu, ouvrait le menu, puis rechargeait pour la ville. Corrigé dans `game_scene.gd` (demande lue avant la première carte), `game_ui.gd` et `loading.gd` (un chargement qui en suit un autre garde le même écran). Branche `chargement`, posée sur `ephemerides`, point de restauration `avant-chargement` (8f413ea). À valider ; non fusionné, non envoyé.

Rendu de la Terre vue de l'espace (22 déc., demande du propriétaire, vidéo de référence) : branche `rendu-terre`, posée sur `chargement`, point de restauration `avant-rendu-terre` (3d142b9). Détails au §14 de `10_PLANETE_ZOOM_CONTINU.md`. À valider ; non fusionné, non envoyé. Trois branches en attente, l'une sur l'autre : `ephemerides`, `chargement`, `rendu-terre`.

Vraies cartes des planètes et nuages animés (22 déc.) : branche `planetes-reelles`, posée sur `rendu-terre`, point de restauration `avant-planetes-reelles`. Détails au §15 de `10_PLANETE_ZOOM_CONTINU.md`. **À rejouer avant fusion** : `test_solaire`, `test_echanges`, `test_i0111`, contrôle du code (interrompus). À valider ; non fusionné, non envoyé. Quatre branches en attente, l'une sur l'autre : `ephemerides`, `chargement`, `rendu-terre`, `planetes-reelles`.

Sol réel et terraformation (22 déc., demandes du propriétaire) : branche `sol-reel`, posée sur `planetes-reelles`, point de restauration `avant-sol-reel` (52f31aa). Détails au §16 de `10_PLANETE_ZOOM_CONTINU.md`. Les tests interrompus de `planetes-reelles` ont été rejoués ici : tous réussis. À valider ; non fusionné, non envoyé. Cinq branches en attente, l'une sur l'autre : `ephemerides`, `chargement`, `rendu-terre`, `planetes-reelles`, `sol-reel`. `test_sol_reel` n'est pas encore dans `menu_tests.ps1`.

Construire sur les reliefs (22 déc., demande du propriétaire) : branche `relief`, posée sur `sol-reel`, point de restauration `avant-relief` (906b90c). Détails au §17 de `10_PLANETE_ZOOM_CONTINU.md`. À valider ; non fusionné, non envoyé.  Constat : avec le rendu logiciel de la machine de travail, changer de carte fait parfois planter le moteur, avant comme après cette branche ; sans carte graphique, prendre les captures sur une seule carte (`IMAGES=dossier` avec `test_relief.gd`).

Zoom sans chargement, étape 1 (23 déc., accord du propriétaire pour cette étape) : branche `zoom-continu`, posée sur `relief`, point de restauration `avant-zoom` (9082b29). Détails au §18 de `10_PLANETE_ZOOM_CONTINU.md`. À valider ; non fusionné, non envoyé.

Zoom sans chargement, étape 2 (23 déc., accord du propriétaire pour cette étape) : branche `raccord-vues`, posée sur `zoom-continu`, point de restauration `avant-raccord` (3b55361). La planète prend l'aspect de la ville avant le fondu ; les villes neuves ne sont plus l'image miroir de leur carré (`endroit`), les anciennes ne bougent pas. Détails au §18 de `10_PLANETE_ZOOM_CONTINU.md`. À valider ; non fusionné, non envoyé.

Zoom sans chargement, étape 3 (23 déc., accord du propriétaire pour cette étape) : branche `remontee`, posée sur `raccord-vues`, point de restauration `avant-remontee` (52f580b). La sortie de la ville vers la planète se fait sans chargement, par la pause ou en insistant sur le zoom arrière. Détails au §18 de `10_PLANETE_ZOOM_CONTINU.md`. À valider ; non fusionné, non envoyé.

Zoom sans chargement, validation et fusion (23 déc., réponse du propriétaire « ● valide les trois étapes du zoom et fusionne tout dans main ») : étapes 1, 2 et 3 du zoom validées ; `main` avancé en avance rapide jusqu'à `remontee` (points de restauration `avant-validation-zoom` = 2173a5d, `avant-fusion-zoom` = d7ea9e5). La fusion apporte aussi, à sa demande, les six changements qui étaient en attente : `ephemerides`, `chargement`, `rendu-terre`, `planetes-reelles`, `sol-reel` et `relief`. Rien n'est envoyé sur GitHub. Restent : fluidité, mémoire vidéo et zoom à deux doigts à vérifier sur un vrai appareil ; `test_sol_reel`, `test_relief`, `test_descente` et `test_remontee` pas encore dans `menu_tests.ps1`.

Menu des tests et envoi (23 déc., réponse du propriétaire « Oui » à l'ajout des quatre tests puis à l'envoi de `main`) : `test_sol_reel`, `test_relief`, `test_descente` et `test_remontee` ajoutés à la série complète (69 tests) et au choix T (10 tests) de `outils/menu_tests.ps1` (point de restauration `avant-menu-zoom` = 2947cba). Danger corrigé avant l'ajout : `test_sol_reel` remplaçait la fiche de la Lune et de Mars du joueur par une fiche sans ville. Tous les tests de la planète qui écrivent des villes utilisent désormais `user://planetes_tests/` (`racine` dans `planete_registre.gd`, `user://planetes/` pour le jeu). Menu non essayé sous Windows ici. Reste : ces tests à lancer sur le PC.

Version `cite-baseline_v1.0-optimisation` (23 déc., demande du propriétaire « REGROUP LES LOT ABCDE en un et apelle cette version cite-baseline_v1.0-optimisation ») : branche `optimisation`, posée sur `main` a2ed919, point de restauration `avant-optimisation`. Elle réunit les cinq lots de l'analyse des ressources : qualité graphique et cadence au repos, secours et sondage, 42 images compressées, journée de l'économie en 8 étapes et des ménages en 4, export allégé. Simulation identique à l'octet près sur 35 jours, et sur 30 jours avec ménages pondérés. Corrigé en route : la qualité automatique ne remontait jamais à 60 images par seconde ; le panneau Paramètres dépassait de l'écran depuis le lot 5+. Noms des étapes d'horloge changés : « économie k/8 », « ménages k/4 ». Mesures, tests et points à vérifier sur le PC : `rapports/V1_OPTIMISATION_RAPPORT.md`. À valider ; non fusionné, non envoyé sur GitHub.

Zoom conduit par le joueur (23 déc., demande du propriétaire « je ne veut pas un zoom automatique c le joueur qui zoom vers la ville ou dezoom vers lorbite ») : branche `zoom-joueur`, posée sur `optimisation` 1f696fb, point de restauration `avant-zoom-joueur`. Plus aucun mouvement de caméra sans le joueur entre l'orbite et la ville, dans les deux sens ; même caméra et même zoom des deux côtés du passage. Le bouton « Retour à la planète » reste un raccourci : un fondu, sans voyage. Détails à la fin du §18 de `10_PLANETE_ZOOM_CONTINU.md`. Nouveau test `test_zoom_joueur` (vrais crans de molette), ajouté au menu : 71 tests. À valider ; non fusionné, non envoyé.

Interface et écran d'accueil (23 déc., demande du propriétaire « Je voudrais refaire l'UI ») : branche `interface`, posée sur `zoom-joueur` 1ca27d5, point de restauration `avant-interface`. Nouvel écran d'accueil avec décor filmé de la Lune à un quartier bâti pour lui, nouvelle partie en deux étapes (système, difficulté), parties séparées dans `user://parties/`, liste des parties, crédits, paramètres en six onglets, mise en page qui s'adapte à la fenêtre et à la taille d'interface. La scène de départ du projet est `bench/accueil/accueil.tscn`. Détails et limites : `11_INTERFACE.md`. Nouveaux tests `test_interface` et `test_accueil`, choix I du menu : 73 tests. Reste au propriétaire : noms des crédits, effets de la difficulté autres que l'argent de départ, essai sur le PC. À valider ; non fusionné, non envoyé. Vu en testant, non corrigé (présent avant cette branche) : sur un clavier AZERTY, Ctrl+Z fait aussi avancer la caméra, car Z sert aux deux.

Style « Orbite » (23 déc., demande du propriétaire « Je choisi orbite », après une maquette de trois styles) : branche `orbite`, posée sur `interface` fdf91b1, point de restauration `avant-orbite`. Mêmes couleurs et mêmes polices à l'accueil, sur la planète et dans la ville ; un mouvement propre à chaque action (ouvrir, fermer, suivant, précédent, onglet, sélection, réglage, survol, clavier, clic, départ). Aucune règle de simulation touchée. Détails : `11_INTERFACE.md` §6. Nouveau test `test_orbite`, choix I du menu : 74 tests. À valider ; non fusionné, non envoyé. Fluidité non mesurée sur une vraie carte graphique.

Écran de jeu « Cadran » et Gestion « Cockpit » (23 déc., demande du propriétaire « Je choisi Cadran et cockpit », après des maquettes de l'écran de jeu et de Gestion) : branche `cadran-cockpit`, posée sur `orbite` aabea6b, point de restauration `avant-cadran-cockpit`. Outils sur le bord d'une planète, options en orbite, fiche reliée au bâtiment ; Gestion devient un tableau de blocs que le joueur compose, avec explications, solutions, recherche, réglages à l'essai et trois blocs épinglés sur la ville. Les six dossiers détaillés sont gardés. Aucune règle de simulation touchée ; l'horloge compte quatre étapes « gestion » au lieu d'une. Détails : `11_INTERFACE.md` §7 et §8. Nouveaux tests `test_cadran` et `test_cockpit`, pas encore ajoutés au menu Windows (74 tests). À valider ; non fusionné, non envoyé. Constat pour le propriétaire, rien n'est changé dans la simulation : dans la ville d'essai, les vols et les sinistres coûtent environ 107 000 € par mois, que l'ancien écran ne montrait pas.

Age Of Serenity, catégorie « Défense » (23 déc., demande du propriétaire « on va utiliser le zonage, on va juste ajouter une catégorie de bâtiment défense ») : dépôt `Age-of-serenity`, points de restauration locaux `avant-defense` et `avant-nom`. Sept bâtiments militaires posés comme des services, nom de projet propre donc sauvegardes séparées. Aucune règle de simulation changée : sans bâtiment militaire, mêmes chiffres que CITÉ. Prix, effectifs et paliers [PI], non validés. Détails : `docs/AGE_OF_SERENITY.md`.

Zoom rapide (23 déc., demande du propriétaire « oui raccourcis le chargement du zoom et du dézoom ») : dépôt `Age-of-serenity`, commits locaux, point de restauration local `avant-zoom-rapide`. Calculs du sol et de la planète sur les autres cœurs, planète et dernière ville gardées en mémoire, ville préparée dès 60 km. Ville de 900 bâtiments : attente de 5,0 s à 2,1 s à la première visite, 0,6 s au retour. Aucune règle de simulation touchée. Détails à la fin du §18 de `10_PLANETE_ZOOM_CONTINU.md`. Nouveaux tests `test_memoire` et `test_approche`, pas encore dans le menu. À valider ; non envoyé. Fluidité et mémoire vidéo non mesurées sur une vraie carte graphique.

Modèles 3D par âge (23 déc., demande du propriétaire « Concentron nous sur Age Of Serenity on va devoir creer des asset avec des visuel coherent celon l age ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-assets-ages`. Lot d'essai : les onze installations de l'Âge I et le même logement aux douze âges (`outils/blender/ages/`), charte dans `docs/CHARTE_VISUELLE.md`. **À valider** : le style de chaque âge. Rien n'est branché dans le jeu. Suite possible : brancher l'Âge I dans le jeu, ou fabriquer les bâtiments de l'Âge II.

Le camp de l'Âge I (24 déc., demande du propriétaire « commence à programmer l'Âge I : le camp de 8 personnes ») : dépôt `Age-of-serenity`. Huit personnes, puis dix-neuf évolutions et douze bâtiments. Détail : `docs/AGE_OF_SERENITY.md` §8 et §9.

Musiques, thème de chaque âge et Carte vivante (24 déc., demandes du propriétaire « Pour le menue pricipale visuele de l age pour lui en jeu je veut la disposition cadrant avec le theme de lage en cour pour le menue gestion … carte vivante » et « Voicie pllus ajoute les fond sonor musical ») : dépôt `Age-of-serenity`, commits locaux, points de restauration locaux `avant-carte-vivante` et `avant-icones-teintees`. Détail : `docs/AGE_OF_SERENITY.md` §10 à §13. **À valider** ; envoyé sur GitHub le 24 décembre avec l'accord du propriétaire (044664b). Reste : décors d'accueil des neuf autres âges, auteurs et licences des musiques.

Le passage à l'Âge II (24 déc., demande du propriétaire « oui envoie sur GitHub et programme le passage à l'Âge II ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-age-2` (044664b). Recherche de passage à la grande tente, Agriculture ou Domestication animale selon la voie suivie, trois bâtiments qui changent de forme, descendants, thème, musique et accueil de l'Âge II. Les parties enregistrées avant se rouvrent. Détail : `docs/AGE_OF_SERENITY.md` §14. Validé et envoyé sur GitHub le 24 décembre (0eb47ac), réponse du propriétaire « Oui pour tout » : il garde l'élevage qui rend le double, les prénoms des descendants et les quatre ajouts de l'Âge I. Suite demandée : les douze autres évolutions et les neuf autres bâtiments de l'Âge II ; retrait de l'ancien film de l'accueil (fait, point de restauration local `avant-retrait-film`).

La suite de l'Âge II (24 déc., même demande, « Oui pour tout ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-age-2-suite` (07b9b84). Les douze autres évolutions, les neuf autres bâtiments, bateau de pêche, chariot, échanges, palissade tracée à la souris, or. Détail : `docs/AGE_OF_SERENITY.md` §15. À valider : les ajouts proposés [PI] de cette partie. Pas envoyé sur GitHub. Pas encore là : combats, passage à l'Âge III.

Pas de route, pas de service (24 déc., demande du propriétaire « Il faut insto d l'age 1 tout batiment qui né pas touche par une route et inactif ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-routes` (79019e3). Dès l'Âge I, un bâtiment qu'aucune route ne touche est inactif ; outil Route (C) pour tracer et effacer ; les parties d'avant sont reliées à l'ouverture ; sauvegarde au format 5. Règle 10 de `docs/ARBRE_DES_AGES.md`, détail : `docs/AGE_OF_SERENITY.md` §16. **Validé le 26 décembre** (« ○ ») ; routes gratuites à l'Âge I, décidé le même jour (« A l'age1 les route son gratuite »). Restent ouverts : les choix proposés [PI] de cette partie, et « Pave les routes et ouvre les ponts » pour l'Ingénierie civile de l'Âge III. Pas envoyé sur GitHub.

Routes reliées et payantes (26 déc., réponse du propriétaire « ● » aux cinq recommandations) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-routes-prix` (130aa06). Un bâtiment n'est en service que si l'on peut suivre une route de lui jusqu'à la grande tente ; à l'Âge II, 1 pierre par maille neuve de 2 m, à l'Âge III, 2 (constante prête). Sauvegarde au format 6 ; une partie au format 5 voit ses bouts de route isolés prolongés. Par la même réponse : autres choix des routes et ajouts de l'Âge II (échanges, bateaux, chariots, prix de la palissade) gardés ; suite choisie, les combats de l'Âge II.

Combats de l'Âge II (26 déc., même réponse « ● », suite choisie par le propriétaire) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-combats` (396e02d). Raids de pillards dès le quatrième jour de l'Âge II ; défenseur, frondeur et archer formés à la maison communautaire ; points de vie, soins, morts ; portes fermées et brèches dans la palissade. Sauvegarde toujours au format 6, avec une partie « combat » en plus. Détail : `docs/AGE_OF_SERENITY.md` §17. Nombres validés par le propriétaire le 26 déc. (« ● oui envoie et commence le passage à l'Âge III »), et envoyés sur GitHub le même jour (bda6996).

Le passage à l'Âge III (26 déc., même message) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-age-3` (bda6996). Huit conditions, dont deux au choix sur quatre ; familles de cinq personnes et 320 habitants au plus ; centre administratif, grenier agrandi et forge ; descendants, habits, thème, musique et accueil « La nef » de l'Âge III ; cases de la maison communautaire en pages. Sauvegarde au format 7. Détail : `docs/AGE_OF_SERENITY.md` §18. Choix validés par le propriétaire le 26 déc. (« ● »), et envoyés sur GitHub le même jour (df7ed7f).

La cité de l'Âge III (26 déc., même réponse « ● ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-age-3-suite` (df7ed7f). Quatorze évolutions sur seize, marché, bâtiment civique, village, temple, aqueduc et rempart ; prix qui bougent, taxe, caravanes vers trois cités inventées, alliance et renforts, impôt, villages qui se nourrissent seuls, routes pavées et ponts. Sauvegarde au format 8. Détail : `docs/AGE_OF_SERENITY.md` §19. Choix validés par le propriétaire le 26 déc. (« ● oui envoie et commence l'armée de l'Âge III »), et envoyés sur GitHub le même jour (54a7dc4).

L'armée de l'Âge III (27 déc., même message) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-armee` (54a7dc4). Camp militaire, Infanterie organisée et Machines de siège : les seize évolutions de l'Âge III sont là. Infanterie légère, infanterie lourde, bélier ; ligne, colonne et carré ; repaire fortifié des pillards, dont la chute arrête les raids. Sauvegarde au format 9. Détail : `docs/AGE_OF_SERENITY.md` §20. Choix validés par le propriétaire le 27 déc. (« ● oui envoie et commence les zones »), et envoyés sur GitHub le même jour (9f0e61f).

Les zones de l'Âge III (27 déc., même message) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-zones` (9f0e61f). Zones agricole et résidentielle tracées le long des routes ; « S'installer », sur ordre ou seul ; familles, métiers, salaires, faim et humeur ; part de 10, 20 ou 30 % au marché ; Grande moisson, Appel aux familles, coup de main ; modèles de fermes et de maisons ; ligne Zones dans la Gestion. Sauvegarde au format 10. Détail : `docs/AGE_OF_SERENITY.md` §21. Nombres validés par le propriétaire le 27 déc. (« ● oui envoie et commence le passage à l'Âge IV »), et envoyés sur GitHub le même jour (ba9df39).

Le passage à l'Âge IV (27 déc., même message) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-age4` (ba9df39). Neuf conditions dont 1 000 habitants ; trois crises tirées au sort (mauvaise récolte, commerce coupé, grand raid) ; ville refaite rue par rue en quatre jours, avec pause ; bâtiment administratif, fermes et maisons du Moyen Âge, habits, prénoms ; bandeau à l'écran ; accueil du Moyen Âge d'après la maquette du propriétaire. Sauvegarde au format 11. Détail : `docs/AGE_OF_SERENITY.md` §22. Validé par le propriétaire le 27 décembre 2026 avec tous ses choix, et envoyé sur GitHub (cad53d2).

La ville de l'Âge IV (27 déc., réponse du propriétaire « ● oui envoie et commence l'Âge IV ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-ville4` (cad53d2). Neuf évolutions ; domaine, atelier, imprimerie, université, chantier naval ; la Grande Halle et le moulin, qui prennent la place du marché et du grenier ; biens d'artisans et livres à vendre ; navires marchands sur la rivière ; maisons à étages. Détail : `docs/AGE_OF_SERENITY.md` §24. Validée par le propriétaire le 27 décembre 2026 avec tous ses choix, et envoyée sur GitHub. Pas encore là : l'armée de l'Âge IV, la zone commerciale.

Le début de partie (27 déc., vidéo et demande du propriétaire) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-depart` (90ae4da). « Nouvelle partie » menait encore à la ville de CITÉ. Elle garde tout le choix de l'endroit, exactement comme dans CITÉ (système, difficulté, planète ou lune, carré), puis ouvre le camp de l'Âge I : huit personnes, dont une tire une charrette avec de quoi bâtir la grande tente communautaire. Le camp est enregistré avec sa planète, se quitte et se retrouve au zoom. Sauvegarde au format 13. Détail : `docs/AGE_OF_SERENITY.md` §23. Validé par le propriétaire le 27 décembre 2026 avec tous ses choix, et envoyé sur GitHub.

Le passage à l'Âge V (28 déc., réponse du propriétaire « ● oui envoie et commence le passage à l'Âge V ») : dépôt `Age-of-serenity`, commit local, points de restauration locaux `avant-age-v` et `avant-age-v-suite` (dda1241). Trois conditions et deux au choix sur quatre, sans crise ni nombre d'habitants ; comptes du commerce sur cinq jours ; hôtel de ville, Ferme royale et Bourse à la place du bâtiment administratif, du grenier et de la Grande Halle ; ville refaite rue par rue une deuxième fois ; habits, prénoms et accueil de la Renaissance. Sauvegarde au format 16. Corrigé pour tous les âges : images réduites des matières, deux défauts de la Gestion. Détail : `docs/AGE_OF_SERENITY.md` §31. Validé par le propriétaire le 28 décembre 2026 (« ● »), et envoyé sur GitHub (785348f).

La ville de l'Âge V (28 déc., même réponse : « … puis que je commence les évolutions et les bâtiments de l'Âge V ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-ville5` (785348f). Douze évolutions civiles ; le fer remplace la pierre ; Fonderie royale et charbon, Manufacture royale et manufacture de tissus, explorateur, trois régions lointaines et galions, intendance, banque et emprunt, immeubles de brique. Corrigé pour tous les âges : navires qui se chevauchaient au quai, reste de temps des artisans, « Hors du territoire ». Sauvegarde au format 17. Détail : `docs/AGE_OF_SERENITY.md` §32. Validée par le propriétaire le 28 décembre 2026, avec tous ses nombres (« ● oui envoie et commence l'armée de l'Âge V »), et envoyée sur GitHub (cb07050).

L'armée de l'Âge V (28 déc., même réponse) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-armee5` (cb07050). Trois évolutions ; manufacture d'armes et mousquetaire, fonderie d'artillerie et canon mobile, forteresse bastionnée ; canons des pillards, château qui peut tomber en ruine et se relever, fort des pillards à bastions et arquebuses ; tenues de la Renaissance. Corrigé pour tous les âges : deux bombardes en batterie ne se chevauchent plus. Sauvegarde au format 18. Détail : `docs/AGE_OF_SERENITY.md` §33. Validée par le propriétaire le 28 décembre 2026, avec tous ses nombres (« ● oui envoie et commence la zone industrielle »), et envoyée sur GitHub (b8a4f96).

La zone industrielle de l'Âge V (28 déc., même réponse) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-industrie5` (b8a4f96). Quatrième zone, ouverte par Mécanismes, Production manufacturière et la Manufacture royale ; fabriques à un maître et deux ouvriers venus des autres quartiers, matières payées à la caisse, part en biens, réserve gardée au choix ; Grande commande ; fumée des fabriques. Sauvegarde au format 19. Détail : `docs/AGE_OF_SERENITY.md` §34. Validée par le propriétaire le 28 décembre 2026, avec tous ses nombres (« ● oui envoie et commence les contrats de la Bourse »), et envoyée sur GitHub (4564a66).

Les contrats de la Bourse, Âge V (28 déc., même réponse) : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-bourse5` (4564a66). Un contrat par matière (nourriture, bois, fer, charbon) : un convoi de deux chariots par jour, 200 contre 60 pièces ; le charbon vaut un gisement ; convoi qui repart chargé quand la livraison est impossible ; matière livrée vendue sans gain pendant cinq jours. Sauvegarde au format 20. Détail : `docs/AGE_OF_SERENITY.md` §35. Validés par le propriétaire le 28 décembre 2026, avec tous leurs nombres (« ● Envoie juste »), et envoyés sur GitHub (3edea96).

Les paysans en trop, Âge V (28 déc., demande du propriétaire « Ok termine age 5 ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-paysans5` (3edea96). Une famille par jour quitte les champs pour la zone la plus récente, si les fermes qui restent nourrissent toutes les familles au complet. Sauvegarde toujours au format 20. Détail : `docs/AGE_OF_SERENITY.md` §36. L'Âge V de l'arbre est entièrement programmé. Validés par le propriétaire le 28 décembre 2026, avec tous leurs nombres (« ● oui envoie et commence le passage à l'Âge VI »).

Le marché achète à la réserve, et quatre corrections (28 déc., même réponse) : dépôt `Age-of-serenity`, points de restauration locaux `avant-reserve5` et `avant-corrections` (0043ce1). À l'Âge V, le marché paie 20 pièces les 100 la nourriture que les récoltes ne donnent pas, et laisse 1 000 (ou 300, ou 3 000). Images des modèles : une seule par matière, dans `modeles/commun/`, compressée. Herbe en carrés plus grands : mesurée, sans gain, non faite. Version nommée `age-of-serenity_v0.5`. Retirés : SunshineClouds2, Plant Generator, six images de la racine, 19 fonctions jamais appelées (`_cherche` et `_dossier`, d'abord comptées avec elles, sont appelées par leur nom : gardées). Sauvegarde toujours au format 20. Détail : `docs/AGE_OF_SERENITY.md` §37.

Le passage à l'Âge VI (28 déc., réponse du propriétaire « ● oui envoie et commence le passage à l'Âge VI ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-age-vi` (8c01fd3). Trois conditions et deux au choix sur quatre ; dépenses et tissus comptés chaque jour ; préfecture, Halle aux grains et Grand magasin ; fermes, maisons, boutiques et, pour la première fois, fabriques refaites rue par rue ; habits et prénoms du XIXe siècle ; accueil à la machine à vapeur ; environnement de test à six âges. Sauvegarde au format 21. Venus ensuite : le reste de l'Âge VI, paragraphes suivants. Détail : `docs/AGE_OF_SERENITY.md` §38.

La ville et l'armée de l'Âge VI (28 et 29 déc., « ● oui envoie et commence les évolutions de l'Âge VI », puis « ● oui envoie et commence l'armée de l'Âge VI ») : dépôt `Age-of-serenity`, envoyées (e1a130c, puis a816531). Charbon, acier, pétrole, mine, usines, électricité, camions, trains, hôpital, école ; fort moderne et réserve, armes à répétition, artillerie rayée, fusils des pillards. Sauvegarde aux formats 22 et 23. Tous leurs nombres validés par le propriétaire le 29 décembre 2026. Détail : `docs/AGE_OF_SERENITY.md` §39 et §40.

La fin de l'Âge VI (29 déc., « ● oui envoie et termine l'age VI en un block ») : dépôt `Age-of-serenity`, commit local, point de restauration local `avant-fin6` (a816531). Zone de bureaux et Grand projet, rayons du Grand magasin, part versée en pièces ; pompiers, police, ambulances, éboueurs, ouvriers des travaux publics, incendies, vols, malaises et ordures ; passage à l'Âge VII, trois monuments, ville refaite rue par rue, accueil au poste de radio, environnement de test à sept âges. Version nommée `age-of-serenity_v0.6`. Sauvegarde au format 24. L'Âge VI de l'arbre est entièrement programmé. Les nombres marqués [PI] sont à valider. Reste pour l'Âge VII : ses évolutions, ses bâtiments, son armée. Détail : `docs/AGE_OF_SERENITY.md` §41 à §43.
