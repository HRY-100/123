# CITÉ — Phase 8 : plan de tests

Rédigé le 10 décembre 2026. Base : révision 17, tests existants (`outils/tests/`), tests prévus dans les sections N de 5.1 à 5.8 et dans les phases 6 et 7, décisions validées jusqu'à P7-D6 et modèle de temps du 10 décembre.

Notation : `fichier.gd:ligne` = vérifié dans la révision 17 ; (nouveau) = à créer ; [PI] = seuil proposé, à calibrer ; [DÉC] = point de décision (§9).

**Statut des tests, règle appliquée partout dans ce document :**
- **EXÉCUTÉ** : lancé réellement, avec un résultat lu dans un journal. Les seuls tests exécutés sont les 12 tests existants de la révision 17, lancés le 9 décembre 2026 pendant la phase 2 (`02_MATRICE_COUVERTURE.md`, §10). Ils vérifient le comportement **actuel**, pas celui de la v11.
- **PROPOSÉ** : décrit, jamais lancé. C'est le cas de **tous** les tests nouveaux de ce plan, car le code qu'ils vérifient n'existe pas encore.
- La rubrique « Résultat réellement observé » ne sera remplie qu'après exécution. Elle porte aujourd'hui la mention « Non exécuté ».

Aucun test n'a été lancé pendant cette phase. Aucun fichier source n'a été modifié.

---

## 1. Tests existants (révision 17) : base de non-régression

| Test | Ce qu'il vérifie | Résultat réel (9 déc. 2026, machine de travail) | Devenir en v11 |
|---|---|---|---|
| `test_compat` | Chargement d'une ancienne sauvegarde (emplacement 3) | EXÉCUTÉ : réussi, 40 bâtiments, 112 routes | Devient le test de la chaîne de migrations (T-SAV-04, T-SAV-05) |
| `test_etat` | Changement de ville, incidents sauvegardés, sauvegarde endommagée | EXÉCUTÉ : 11 / 11 | Conservé ; ses vérifications de `bad` sont remplacées par `occ` et `hp` (T-LOG-14) |
| `test_menages` | Ménages, groupes, rechargement des habitants | EXÉCUTÉ : 20 réussis, 0 échec | Conservé ; les groupes deviennent des ménages pondérés (T-DEM-10) |
| `test_phase2` | Entreprises, loyers, logement social, déménagements | EXÉCUTÉ : 18 réussis, 0 échec | Mis à jour : fermeture avec local vacant au lieu d'un repreneur immédiat (T-ECO-16) |
| `test_phase3` | Lieux de travail, écoles, voitures, stationnement, piétons | EXÉCUTÉ : 19 réussis, 0 échec | Conservé |
| `test_phase3b` | Sens uniques, ronds-points, bus, deux-roues, taxis, secours | EXÉCUTÉ : 26 réussis, 0 échec | Mis à jour : choix de mode par coût au lieu de tirages (T-MOB-15) |
| `test_phase45` | Éclairage, délinquance, secours, réseaux, sauvegarde 10 | EXÉCUTÉ : 29 réussis, 0 échec | Conservé (T-SER-17) |
| `test_run` | Partie complète jusqu'à « TEST FIN » | EXÉCUTÉ : atteint « TEST FIN » | Conservé (T-GOV-14) |
| `test_audit` | Mesures de coût | EXÉCUTÉ : mesures relevées, sans verdict | Étendu aux étapes d'horloge (`07_02`, §12) |
| `test_input` | Souris et clavier | EXÉCUTÉ : 38 / 38 en fenêtre 1920 × 1080 (15 échecs en mode sans affichage, dus à la taille de fenêtre de 64 × 64) | Conservé |
| `test_ui` | Boutons et captures | EXÉCUTÉ : 261 boutons, 0 sans action ; 25 captures **non vérifiées** (pas de rendu sans carte graphique) | Captures à faire sur le PC du propriétaire |
| `test_ui_rapide` | Captures rapides | EXÉCUTÉ : **non concluant** (pas de rendu) | Idem |

**Règle :** chaque lot de la feuille de route (phase 9) relance ces 12 tests. Un test mis à jour l'est dans le même lot que le changement qui l'impose, avec la justification écrite dans le test.

---

## 2. Organisation des tests

### 2.1 Trois niveaux

| Niveau | Portée | Durée visée | Exemples |
|---|---|---|---|
| **Unitaire** | Une fonction ou une règle, sans scène 3D ni ville complète | < 1 s chacun | table de mortalité, choix de mode, calendrier, migration d'un dictionnaire, réparation d'une référence |
| **Intégration** | Plusieurs systèmes, à travers l'horloge et le bus d'événements, sur une ville de référence | ≤ 2 min | fermeture d'entreprise en 17 étapes, sauvegarde au milieu d'une chaîne |
| **Simulation** | Comportement d'ensemble sur une longue durée, plusieurs graines, critères statistiques | ≤ 10 min par séquence | stabilité sur 360 jours, taux démographiques, absence d'oscillation |

### 2.2 Méthode d'exécution

- **Même forme que les tests existants**, sans dépendance nouvelle [DÉC P8-D1] : un script `extends SceneTree` lancé par `godot --headless --path . -s res://outils/tests/<test>.gd`, avec `check(nom, condition, détail)` qui écrit `TEST OK` ou `TEST ÉCHEC` et un code de sortie non nul en cas d'échec (modèle : `outils/tests/test_etat.gd`).
- **Ville de référence** (nouveau, `outils/tests/ville_ref.gd`) : graine fixe, carte plaine, ville construite par `_diag._auto_city()` (déjà utilisé par `test_etat`), puis une sauvegarde v11 figée qui sert de point de départ commun.
- **Avance du temps sans attente** : `sim_clock.run_days(n)` (nouveau, réservé aux tests et au rattrapage d'absence) exécute les étapes du jour dans l'ordre, sans rendu ni trafic dessiné. L'instantané de trafic est alors fourni par un gabarit fixe. Les tests de mobilité qui ont besoin du vrai trafic avancent le temps en temps réel accéléré, à × 8.
- **Forçage** (nouveau, `outils/tests/forcer.gd`) : fonctions pour imposer un état (mettre une entreprise en faillite, une canicule, une approbation…), sans passer par l'interface.
- **Lecture des résultats** : par le journal d'événements (`kind`, `day`, `src`, `ids`, `cause`), le grand livre et les données des systèmes. Jamais par l'affichage.
- **Durée** : les exécutions longues ont déjà été interrompues sur la machine de travail. Aucune séquence ne dépasse 10 minutes ; les tests de simulation sont découpés en séquences enchaînées par une sauvegarde.

### 2.3 Invariants vérifiés après chaque jour simulé (tous les tests d'intégration et de simulation)

| N° | Invariant | Source |
|---|---|---|
| INV-01 | Population affichée = Σ (taille × poids) des ménages | architecture §9, T-DEM-07 |
| INV-02 | Chaque personne appartient à un seul ménage ; chaque ménage non « Rue » occupe un logement existant | 5.1, 5.3 |
| INV-03 | Pour chaque entreprise et chaque niveau : Σ poids des titulaires ≤ postes ouverts | T-ECO-06 |
| INV-04 | Une personne a au plus un emploi et au plus une école | 5.2, 5.4 |
| INV-05 | Σ des écritures du grand livre depuis l'ouverture = solde − solde d'ouverture | T-GOV-06 |
| INV-06 | Aucune référence vers une entité disparue (ménage, logement, entreprise, institution, lien) | `07_01` §4 |
| INV-07 | Aucun identifiant ≥ compteur de son type dans le registre | `07_01` §3 |
| INV-08 | Âges croissants ; aucune date de naissance dans le futur | 5.1 |
| INV-09 | Aucune valeur hors de ses bornes : `hp` entre 0 et 100, satisfaction entre 0 et 1, stocks ≥ 0, impôts entre 0 et 20 | 5.2, 5.3, 5.6, T-GOV-08 |
| INV-10 | Chaque événement dont `cause` est renseignée renvoie à un événement existant et plus ancien | phase 6, T-INT-08 |
| INV-11 | Liens sociaux réciproques, 6 au plus hors famille | P5.6-D1 |
| INV-12 | Aucun effet appliqué deux fois : un événement donné n'est traité qu'une fois par chaque abonné | phase 6, T-ECO-05 |

Un invariant violé fait échouer le test, avec le jour, l'entité et la dernière étape d'horloge exécutée.

---

## 3. Les 13 tests demandés par le prompt maître

Chaque fiche donne les 9 rubriques demandées. Les délais suivent le modèle de temps validé : un jour = 120 s, une année de vie = 3 jours, vrais mois de 28 à 31 jours.

### T-OBL-01 — Naissance et vieillissement

- **Identifiant :** T-OBL-01 (regroupe T-DEM-01, T-DEM-02, T-DEM-03, T-DEM-08). Niveaux : unitaire et intégration.
- **Objectif :** vérifier qu'une naissance crée une personne complète dans un ménage, et que le vieillissement fait franchir les âges clés au bon jour.
- **État initial :** ville de référence ; un ménage « couple femme-homme » de 30 et 32 ans, logement avec une pièce libre.
- **Données d'entrée :** probabilité de naissance forcée à 1 pour ce ménage ; `DEMO_YEAR_DAYS` = 3.
- **Action déclenchante :** `run_days(1)`, puis `run_days(54)` (18 années de vie).
- **Résultat attendu :**
  - jour 1 : un `pid` nouveau, âge 0, rattaché au ménage ; `size` + 1 ; population + 1 ; un événement `naissance` ;
  - à 3 ans (jour 9) : statut élève, école attribuée ou « sans place » compté ;
  - à 18 ans (jour 54) : statut étudiant, chômeur ou occupé.
  - Table de mortalité (unitaire) : espérance de vie à la naissance dans [80 ; 86].
- **Invariants :** INV-01, INV-02, INV-07, INV-08.
- **Méthode d'exécution :** `outils/tests/test_v11_demographie.gd` (nouveau), sans affichage, avec forçage de la probabilité.
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_menages` (EXÉCUTÉ, 20 / 20) vérifie les tranches d'âge à 3 valeurs de la révision 17, pas les naissances, qui n'existent pas.

### T-OBL-02 — Formation d'un ménage

- **Identifiant :** T-OBL-02 (5.1 C.6, T-DEM-11). Intégration.
- **Objectif :** vérifier la mise en couple de deux adultes seuls et la décohabitation d'un jeune adulte, avec leurs conséquences sur le logement.
- **État initial :** deux adultes seuls de 28 et 30 ans dans deux logements ; un ménage parent avec un enfant de 20 ans ; un seul logement libre en ville.
- **Données d'entrée :** probabilités de mise en couple et de départ du foyer forcées à 1 pour ces personnes.
- **Action déclenchante :** `run_days(1)`.
- **Résultat attendu :**
  - les deux adultes forment un ménage (`formed` = jour 1), installé dans le plus grand des deux logements s'il a la place ; l'autre logement est libéré ;
  - le jeune adulte forme un ménage d'une personne et prend le logement libre ; sans logement libre, il reste chez ses parents et `leave_fail` augmente ;
  - événements `mise_en_couple` et `decohabitation`.
- **Invariants :** INV-01, INV-02, INV-06.
- **Méthode d'exécution :** `test_v11_demographie.gd`.
- **Résultat réellement observé :** Non exécuté. Aucune couverture actuelle : la composition des ménages est figée à leur création (`households.gd:81-86`).

### T-OBL-03 — Départ d'un habitant

- **Identifiant :** T-OBL-03 (T-DEM-05, P6-D1, T-INT-08). Intégration et simulation.
- **Objectif :** vérifier que les départs de la ville viennent de décisions de ménages, avec une cause traçable, et respectent le plafond de 2 % des ménages par an.
- **État initial :** ville de référence ; 20 ménages au chômage depuis plus d'une année de vie, sans logement abordable.
- **Données d'entrée :** réglages par défaut.
- **Action déclenchante :** `run_days(9)` (3 années de vie).
- **Résultat attendu :**
  - des départs ont lieu, tous rattachés par `cause` à un `licenciement` ou à un taux d'effort excessif ;
  - au plus 2 % des ménages de la ville partent par année de vie ;
  - chaque départ libère le logement, retire les personnes, met fin à leurs emplois et à leurs liens ;
  - les droits au chômage, comptés en mois, ne sont pas raccourcis par les années de vie (P6-D1).
- **Invariants :** INV-01, INV-03, INV-06, INV-10, INV-11.
- **Méthode d'exécution :** `test_v11_demographie.gd`.
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase2` (EXÉCUTÉ, 18 / 18) vérifie les départs pour taux d'effort de la révision 17, qui coexistent avec un flux agrégé (`city_life.gd:344`).

### T-OBL-04 — Recrutement

- **Identifiant :** T-OBL-04 (T-ECO-06, T-ECO-10, T-MOB-01). Intégration.
- **Objectif :** vérifier qu'un poste ouvert est pourvu par un chômeur qualifié selon la distance, sans dépasser les postes ouverts.
- **État initial :** une entreprise de 10 postes (6 au niveau 0, 4 au niveau 1), 0 titulaire ; 30 chômeurs de qualifications variées à des distances connues.
- **Données d'entrée :** salaires de la grille de 5.2.
- **Action déclenchante :** `run_days(2)`.
- **Résultat attendu :**
  - 10 titulaires au plus, aucun sous-qualifié ;
  - les candidats retenus sont parmi les plus proches à qualification suffisante ;
  - `hired_on` renseigné, événement `embauche` pour chacun ;
  - le revenu des ménages concernés change à la clôture du mois suivant (salaire au prorata) ;
  - les trajets « travail » augmentent le jour ouvré suivant.
- **Invariants :** INV-03, INV-04.
- **Méthode d'exécution :** `test_v11_economie.gd` (nouveau).
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase3` (EXÉCUTÉ, 19 / 19) vérifie l'attribution d'un lieu de travail selon la cible globale `jobs_target` (`citizens.gd:584-620`), sans qualification.

### T-OBL-05 — Licenciement

- **Identifiant :** T-OBL-05 (T-ECO-02, T-LOG-01, T-ECO-05). Intégration.
- **Objectif :** vérifier qu'une baisse d'activité supprime des postes et licencie les titulaires une seule fois, avec des effets différés sur le ménage.
- **État initial :** entreprise de 10 titulaires ; un ménage dont l'unique actif y travaille.
- **Données d'entrée :** activité forcée de 1 à 0,5.
- **Action déclenchante :** `run_days(1)`, puis jusqu'à la clôture du mois et un mois de plus.
- **Résultat attendu :**
  - jour même : 5 postes supprimés, 5 licenciements, les moins anciens d'abord, un événement `licenciement` chacun, aucun en double ;
  - jour même : taux d'effort du ménage > 0,33, état « Difficulté » ;
  - lendemain : recherche d'emploi et chômage du quartier recalculé (P6-D2) ;
  - fin du mois : salaire au prorata ; mois suivant : aide chômage de 950 € versée hors caisse municipale (P5.4-D1).
- **Invariants :** INV-03, INV-05, INV-10, INV-12.
- **Méthode d'exécution :** `test_v11_economie.gd`.
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase3` (EXÉCUTÉ) vérifie l'excédent de la cible globale (`citizens.gd:607-620`), sans décision de l'entreprise.

### T-OBL-06 — Faillite

- **Identifiant :** T-OBL-06 (scénario de la phase 6, §5 ; T-INT-01 ; T-ECO-01, 03, 04, 09). Intégration.
- **Objectif :** dérouler les 17 étapes datées de la fermeture d'entreprise.
- **État initial :** ville de référence ; un commerce de 12 titulaires, trésorerie forcée sous `CASH_FAIL`.
- **Données d'entrée :** réglages par défaut.
- **Action déclenchante :** `run_days(1)`, puis jusqu'à J + 3 mois.
- **Résultat attendu :** les 17 étapes de la phase 6, dans l'ordre et aux délais indiqués :
  - le jour J : fermeture, local vacant, 12 licenciements ;
  - le lendemain : chômage du quartier recalculé ;
  - à la clôture du mois : recettes fiscales en baisse ;
  - aucune reprise du local avant 2 jours ;
  - aucun appel à `_degrade` (le code actuel l'appelle, `economy.gd:240`) ;
  - recettes des commerces voisins en baisse le lendemain, à ± 5 %.
- **Invariants :** INV-03, INV-05, INV-06, INV-10, INV-12.
- **Méthode d'exécution :** `test_v11_interactions.gd` (nouveau), lecture du journal étape par étape.
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase2` (EXÉCUTÉ) vérifie la faillite de la révision 17, avec un repreneur immédiat et une dégradation du bâtiment (A5) : c'est le comportement que la v11 remplace.

### T-OBL-07 — Démolition d'un logement occupé

- **Identifiant :** T-OBL-07 (5.3 C.2, T-LOG-08). Intégration.
- **Objectif :** vérifier qu'une démolition, décidée par le joueur ou après une condamnation, ne laisse aucun ménage sans état défini ni aucune référence cassée.
- **État initial :** un immeuble de 8 logements occupés (8 ménages, dont 2 avec des enfants scolarisés et 5 actifs employés) ; 3 logements libres ailleurs ; un foyer d'hébergement de 4 places.
- **Données d'entrée :** deux variantes : démolition par l'outil du joueur, et `hp` forcé sous 10 (condamnation, puis démolition après 6 jours).
- **Action déclenchante :** démolition, puis `run_days(7)`.
- **Résultat attendu :**
  - les ménages sont évacués et cherchent un logement : 3 sont relogés, 4 passent « Hébergé » au foyer, 1 « Rue » ;
  - les emplois et les écoles sont conservés s'ils restent accessibles ;
  - variante condamnation : évacuation au jour de la condamnation, démolition 6 jours plus tard, jamais avant ;
  - les cases sont libérées ; événements `evacuation` et `demolition`.
- **Invariants :** INV-01, INV-02, INV-04, INV-06.
- **Méthode d'exécution :** `test_v11_logement.gd` (nouveau).
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase2` (EXÉCUTÉ) couvre les expulsions (`citizens.evict`, `citizens.gd:189`), pas la démolition d'un immeuble occupé.

### T-OBL-08 — Saturation d'une école

- **Identifiant :** T-OBL-08 (T-SER-02, T-SER-03, T-SER-09). Intégration.
- **Objectif :** vérifier qu'une école pleine crée une liste d'attente, que les places libérées vont aux plus anciens en attente, et qu'une nouvelle école n'a de capacité qu'après son chantier et ses embauches.
- **État initial :** une école de capacité 100, 100 élèves ; 20 enfants qui atteignent 3 ans dans les 3 jours.
- **Données d'entrée :** réglages par défaut ; puis construction d'une seconde école.
- **Action déclenchante :** `run_days(3)`, puis construction, puis `run_days(15)`.
- **Résultat attendu :**
  - 20 enfants « éligibles non couverts » en liste d'attente, avec la date d'inscription ;
  - saturation et qualité de l'école mises à jour ;
  - nouvelle école : capacité nulle pendant le chantier, puis montée avec les embauches, pleine en 10 jours au plus si les candidats existent ;
  - places attribuées dans l'ordre de la liste.
- **Invariants :** INV-04, INV-06.
- **Méthode d'exécution :** `test_v11_services.gd` (nouveau).
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase3` (EXÉCUTÉ) vérifie l'affectation à l'école dans la limite des places (`SVC_CAPACITY`) ; la révision 17 n'a pas de liste d'attente (SER-06).

### T-OBL-09 — Incident médical

- **Identifiant :** T-OBL-09 (T-SER-10, T-SER-11, T-DEM-15, T-DEM-16). Intégration.
- **Objectif :** vérifier la chaîne : attente de consultation, puis malaise, puis ambulance, puis hospitalisation ou décès, avec ses plafonds.
- **État initial :** clinique saturée (file d'attente de 30 personnes) ; une personne de 80 ans en file depuis 6 jours ; une ambulance disponible.
- **Données d'entrée :** probabilité de malaise forcée à 1 pour cette personne ; réglage des décès liés aux incidents par défaut.
- **Action déclenchante :** `run_days(1)`, puis jusqu'à la fin de l'intervention.
- **Résultat attendu :**
  - incident `T_MED` créé, ambulance envoyée ;
  - délai d'intervention mesuré : sous `MED_HOSP` (`dispatch.gd:24`), hospitalisation de 1 à 3 jours, personne hors activité ;
  - au-delà du délai : cas grave selon les règles de décès liés aux incidents de 5.1, dans leurs plafonds ;
  - événements reliés par `cause` (`attente` → `malaise` → `hospitalisation` ou `deces`).
- **Invariants :** INV-01, INV-06, INV-10.
- **Méthode d'exécution :** `test_v11_services.gd` ; trafic en temps réel accéléré pour le trajet de l'ambulance.
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase45` (EXÉCUTÉ, 29 / 29) vérifie les malaises et les ambulances de la révision 17, qui ne viennent pas d'une file de consultation.

### T-OBL-10 — Création d'une ligne de bus

- **Identifiant :** T-OBL-10 (scénario de la phase 6, §6.3 ; T-INT-04 ; T-MOB-02, 05, 08). Intégration.
- **Objectif :** vérifier qu'une ligne nouvelle change les coûts de trajet et les choix de mode des ménages qu'elle dessert, et ceux-là seulement.
- **État initial :** deux quartiers A et B à 2 km, sans ligne ; 40 % de ménages sans voiture en A.
- **Données d'entrée :** ligne A–B, 4 bus, tarif 1,50 €.
- **Action déclenchante :** création de la ligne, puis 5 jours de jeu à × 8.
- **Résultat attendu :**
  - coût généralisé moyen A→B en baisse pour les ménages sans voiture ;
  - part du bus en hausse sur les paires desservies, inchangée ailleurs à ± 2 points ;
  - aucun choix « bus » sans liaison, aucun choix « voiture » sans voiture libre ;
  - recettes au grand livre avec le facteur `ECHELLE_EUROS` ;
  - mode habituel modifié seulement après le temps prévu par 5.5.
- **Invariants :** INV-05, INV-09.
- **Méthode d'exécution :** `test_v11_mobilite.gd` (nouveau), avec le vrai trafic.
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_phase3b` (EXÉCUTÉ, 26 / 26) vérifie les bus avec passagers de la révision 17, dont le choix de mode est un tirage (`_pick_mode`, `citizens.gd:412`).

### T-OBL-11 — Épisode météorologique extrême

- **Identifiant :** T-OBL-11 (scénario de la phase 6, §6.2 ; T-INT-03 ; T-ENV-08, 09, 12). Intégration.
- **Objectif :** vérifier qu'une canicule et une inondation produisent leurs effets différés et prennent fin, et qu'aucun épisode ne démarre pendant le rattrapage d'absence.
- **État initial :** ville de référence en été ; 300 personnes de 75 ans et plus ; quartier bas et imperméable près d'une rivière.
- **Données d'entrée :** réglage « Normaux » ; canicule forcée pendant 5 jours ; forte pluie forcée pendant 1 jour.
- **Action déclenchante :** forçage, puis `run_days(10)`.
- **Résultat attendu :**
  - canicule : demande d'électricité + 15 % ; besoins de soins des 75 ans et plus en hausse dès le 2e jour ; crise déclarable ; retour à la normale après l'épisode ;
  - inondation : seules les cases basses, imperméables et proches de l'eau sont touchées ; dégâts en `hp` ; un bassin de rétention réduit le risque ;
  - réglage « Désactivés » : aucun épisode en 360 jours ;
  - rattrapage d'absence (`catching_up` vrai) : aucun épisode démarré.
- **Invariants :** INV-09, INV-10.
- **Méthode d'exécution :** `test_v11_environnement.gd` (nouveau).
- **Résultat réellement observé :** Non exécuté. Aucune couverture actuelle : la météo de la révision 17 est seulement visuelle (A7, `weather.gd:76-79`).

### T-OBL-12 — Mise en place d'une politique municipale

- **Identifiant :** T-OBL-12 (scénario de la phase 6, §6.4 ; T-INT-05 ; T-GOV-01 à 05, T-GOV-10). Intégration.
- **Objectif :** vérifier qu'une politique passe par l'instruction, s'applique après délai, est payée par tranches au grand livre et produit un résultat mesuré.
- **État initial :** ville de référence ; service Urbanisme avec des agents ; 40 logements dont `hp` < 50.
- **Données d'entrée :** politique « rénovation des logements », budget de 20 000, durée de 6 mois.
- **Action déclenchante :** adoption de la politique, puis 6 mois de jeu.
- **Résultat attendu :**
  - aucune dépense pendant l'instruction ; puis des tranches pendant les travaux ;
  - écritures « politiques » égales au coût engagé, solde en baisse d'autant ;
  - postes de Bâtiment et travaux en hausse pendant les chantiers ;
  - qualité moyenne des logements ciblés en hausse ;
  - approbation des ménages ciblés en hausse ; résultat mesuré publié ;
  - variante : Urbanisme sans agent → politique bloquée en instruction.
- **Invariants :** INV-05, INV-03, INV-09.
- **Méthode d'exécution :** `test_v11_gouvernance.gd` (nouveau).
- **Résultat réellement observé :** Non exécuté. Couverture actuelle partielle : `test_run` (EXÉCUTÉ) passe par les contrats et les dilemmes de la révision 17, sans instruction ni tranches.

### T-OBL-13 — Sauvegarde et rechargement

- **Identifiant :** T-OBL-13 (T-SAV-01, 02, 04, 07, 08, 09 ; T-INT-06 ; T-INT-09). Unitaire et intégration.
- **Objectif :** vérifier qu'une partie sauvegardée puis rechargée à n'importe quel moment suit exactement le même cours qu'une partie non interrompue, et qu'aucune sauvegarde n'est perdue ni abîmée.
- **État initial :** ville de référence ; une fermeture d'entreprise au jour J.
- **Données d'entrée :** même graine, même suite d'actions pour deux parties.
- **Action déclenchante :** partie 1 sans interruption pendant 30 jours ; partie 2 sauvegardée à J (file du lendemain non vide), rechargée, puis menée jusqu'au même jour.
- **Résultat attendu :**
  - journaux d'événements identiques jour par jour ; état final identique (personnes, ménages, entreprises, grand livre, générateurs) ;
  - le chômage du quartier est recalculé une seule fois, le lendemain ;
  - arrêt simulé à chaque étape de l'écriture atomique : emplacement toujours chargeable ;
  - migration d'une sauvegarde v10 reproductible octet pour octet, fichier d'origine conservé (`ville_N.v10.json`, P7-D1) ;
  - 10 références cassées → 10 réparations dans le rapport, population conservée.
- **Invariants :** tous (INV-01 à INV-12), vérifiés juste avant la sauvegarde et juste après le rechargement.
- **Méthode d'exécution :** `test_v11_sauvegarde.gd` (nouveau) ; comparaison des deux journaux et des deux dictionnaires de sauvegarde.
- **Résultat réellement observé :** Non exécuté. Couverture actuelle : `test_menages` (EXÉCUTÉ) vérifie que les habitants, ménages, profils, âges et emplois sont identiques après rechargement ; `test_etat` (EXÉCUTÉ, 11 / 11) vérifie les incidents sauvegardés et le refus d'une sauvegarde endommagée ; `test_compat` (EXÉCUTÉ) vérifie le chargement de l'emplacement 3. Aucun ne vérifie la continuité exacte du cours de la partie, impossible en révision 17 (états des générateurs non sauvegardés, `07_01` §5).

---

## 4. Tests de simulation (longue durée)

| ID | Objet | Critère [PI] | Reprend |
|---|---|---|---|
| T-SIM-01 | Stabilité sans intervention | 5 graines × 360 jours : chômage entre 3 et 20 %, aucune oscillation de période inférieure à 10 jours dont l'amplitude dépasse 3 points | T-INT-07, T-ECO-11 |
| T-SIM-02 | Démographie | 5 000 habitants, 72 jours (24 années de vie) : natalité et mortalité dans les fourchettes de 5.1 ; pyramide sans trou | T-DEM-09 |
| T-SIM-03 | Spirale de fermetures | 30 % des entreprises fermées d'un coup : la spirale s'arrête (amortisseurs de la phase 6, §7) ; chômage revenu sous 20 % en 90 jours | phase 6 §7 |
| T-SIM-04 | Ville sans services | Aucune station : décès liés aux incidents ≤ 20 % des décès ; aucune division par zéro ni valeur non numérique | T-DEM-16 |
| T-SIM-05 | Moral | Ville de référence : moral moyen à ± 3 points de la révision 17 sur 30 jours | T-SOC-05 |
| T-SIM-06 | Air | Sans vent, trafic ni chauffage : air moyen à ± 10 % de la révision 17 | T-ENV-06 |
| T-SIM-07 | Mandats | 3 mandats (54 jours) sans intervention : élections tenues, partie continue après une défaite, aucune fin de partie sans faillite durable | T-GOV-11, T-GOV-20 |
| T-SIM-08 | Faillite durable | Solde forcé négatif : tutelle à 6 mois ; fin de partie à 12 mois de tutelle sans redressement, et seulement dans ce cas | P5.8-D7, T-GOV-20 |
| T-SIM-09 | Rattrapage | 30 jours rattrapés : invariants respectés chaque jour ; aucune canicule, crise ni dilemme démarré ; résumé produit | `07_02` §9.2, T-PERF-06 |
| T-SIM-10 | Endurance | 10 parties de 360 jours : mémoire sans croissance continue | T-PERF-10 |

Chaque test de simulation tourne en séquences de 10 minutes au plus, enchaînées par une sauvegarde v11. Cela vérifie aussi, à chaque reprise, que la sauvegarde ne change pas le cours de la partie.

---

## 5. Catalogue complet des tests proposés

Les tests des phases 5 à 7 restent dans leurs documents, qui en donnent les critères. Ce tableau les classe par niveau et par fichier de test. **Tous sont PROPOSÉS, aucun n'est exécuté.**

| Fichier de test (nouveau) | Tests | Unitaires | Intégration | Simulation |
|---|---|---|---|---|
| `test_v11_demographie.gd` | T-DEM-01 à 18, T-OBL-01 à 03 | 08, 17 | 01 à 07, 10 à 12, 15, 16, 18 | 09 |
| `test_v11_economie.gd` | T-ECO-01 à 16, T-OBL-04, 05 | 06 à 08, 10 | 01 à 05, 09, 12 à 14 | 11 |
| `test_v11_logement.gd` | T-LOG-01 à 14, T-OBL-07 | 05 à 07, 10, 11 | 01 à 04, 08, 12, 13 | 09 |
| `test_v11_services.gd` | T-SER-01 à 17, T-OBL-08, 09 | 05, 06, 09 | 01 à 04, 08, 10 à 13, 15, 16 | 14 |
| `test_v11_mobilite.gd` | T-MOB-01 à 15, T-OBL-10 | 05, 08, 12 | 01 à 04, 06, 09 à 11, 14 | 07 |
| `test_v11_social.gd` | T-SOC-01 à 13 | 06, 11 | 01 à 04, 07 à 10, 13 | 05 |
| `test_v11_environnement.gd` | T-ENV-01 à 14, T-OBL-11 | 07, 10 | 01 à 05, 08, 09, 11, 14 | 06, 12 |
| `test_v11_gouvernance.gd` | T-GOV-01 à 21, T-OBL-12 | 06, 08, 16, 19 | 01 à 05, 07, 09 à 13, 15, 17, 18, 21 | 14, 20 |
| `test_v11_interactions.gd` | T-INT-01 à 10, T-OBL-06 | — | 01 à 06, 08, 10 | 07, 09 |
| `test_v11_sauvegarde.gd` | T-SAV-01 à 15, T-OBL-13 | 01, 06, 10, 13, 14 | 02 à 05, 07 à 09, 11, 12, 15 | — |
| `test_v11_simulation.gd` | T-SIM-01 à 10 | — | — | tous |
| `test_audit.gd` (étendu) | T-PERF-01 à 10, et les tests de coût T-DEM-13, T-ECO-15, T-SER-07, T-MOB-13, T-SOC-12, T-ENV-13 | — | 02 à 05, 08 | 01, 06, 07, 09, 10 |

Les tests de non-régression (T-DEM-14, T-ECO-16, T-LOG-14, T-SER-17, T-MOB-15, T-GOV-14) consistent à relancer les 12 tests existants (§1).

**Contrôles du code** (sans exécution du jeu, par recherche dans les sources) : aucune écriture de `bad` (T-LOG-07), de `_money` hors `ledger.gd` (T-GOV-06), de `_mood` hors `social.gd` (T-SOC-11), de `_residents` (T-DEM-07) ; plus aucune lecture de `sim._v_on` ou `sim._v_seg` dans `_new_accident` (T-MOB-12) ; plus aucun `randi()` ou `randf()` global dans la simulation (`07_01` §5.4). Ils sont regroupés dans `outils/tests/controle_code.py` (nouveau) et lancés avec les tests.

---

## 6. Tests à faire sur le PC du propriétaire

Ils demandent un rendu réel ou la machine cible, et ne peuvent pas être exécutés sur la machine de travail :
- captures de `test_ui` (25) et de `test_ui_rapide` (3) ;
- temps GPU par image sur la GTX 1050 Ti (risque R4) ;
- T-PERF-01, 05, 06, 07, 08 dans le jeu exporté pour Windows (`07_02`, §12.2) ;
- comportement de la fenêtre réduite sous Windows (P7-D6).

---

## 7. Critères d'acceptation d'un lot

Un lot de la feuille de route (phase 9) est livrable quand :
1. ses tests propres sont tous réussis ;
2. les 12 tests existants sont réussis, ou mis à jour dans le même lot avec une justification écrite ;
3. les invariants INV-01 à INV-12 tiennent pendant tous les tests d'intégration et de simulation du lot ;
4. les contrôles du code qui le concernent passent ;
5. les résultats sont recopiés dans ce document, rubrique « Résultat réellement observé », avec la date, la machine, la durée et le nom du journal.

Ce sont les conditions de la décision P8-D2.

---

## 8. Registre des exécutions

| Date | Machine | Tests | Résultat | Journal |
|---|---|---|---|---|
| 9 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | 12 tests existants, révision 17 | 11 réussis ; `test_input` réussi seulement en fenêtre 1920 × 1080 (38 / 38) ; captures non vérifiées | `logs_p2/` |
| 10 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | 12 tests existants, révision 17 (intervention I-00-01) | Identiques au 9 déc. ; `test_input` 38 / 38 en fenêtre 1920 × 1080 en un seul passage ; captures non vérifiées | `rapports/journaux_I-00-01/` |
| 10 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Socle v11 : `test_socle`, `controle_code.py` (intervention I-00-03) | `test_socle` 15 / 15 (invariants actifs sans échec, contre-épreuve détectée) ; contrôle du code : 0 règle active, comptes de départ notés | `rapports/journaux_I-00-03/` |
| 10 déc. 2026 | PC du propriétaire, i5-9300H, GTX 1050 Ti, Godot 4.7.2 | `mesure_pc.gd`, profils 1 000, 10 000, 25 000 (intervention I-00-02) | GPU limitant (48 à 98 ms par image), rendu processeur 2 à 4 ms ; qualité automatique active, valeurs non retenues comme référence ; série à qualité fixe non reçue | `rapports/journaux_I-00-02/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0101` (T-GOV-08, T-SAV-14), contrôles C-08 et C-09, 10 tests existants (intervention I-01-01) | `test_i0101` 10/10 ; contrôles 0 échec ; tests existants identiques à la référence, `test_run` sans erreur `raw_to_base64` ; `test_phase3b` 25/26 en parallèle, 26/26 seul | `rapports/journaux_I-01-01/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0102` (T-INT-10 mécanisme, T-PERF-02, ordre à × 1, × 8 et `run_days`), comparaison 30 jours (2 passages avant, 2 après), 12 tests existants (intervention I-01-02) | `test_i0102` 15/15 ; écart 30 jours 1,83 % au plus (variation naturelle jusqu'à 1,83 %) ; horloge 5,67 ms au plus par image ; tests existants verts ; `test_input` : un plantage (Flânerie) puis 38/38 | `rapports/journaux_I-01-02/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0103` (T-SAV-10, calendrier sur 12 mois, flux au prorata, migration), `test_i0102` adapté, comparaison 30 jours (2 passages), 12 tests existants, contrôle C-10 (intervention I-01-03) | `test_i0103` 15/15 ; `test_i0102` 15/15 (horloge 5,77 ms au plus par image) ; tests existants verts ; `test_input` 38/38 ; écart 30 jours 1,72 % au plus contre I-01-02 (2,06 % entre deux passages du même code) ; 3 règles du contrôle du code actives, 0 échec | `rapports/journaux_I-01-03/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0104` (INV-07 étendu, 10 000 retraits aléatoires, 360 jours sans réutilisation, chargement), contre-épreuve, comparaison 30 jours (2 passages), 13 tests existants, contrôle C-11 (intervention I-01-04) | `test_i0104` 17/17 (contre-épreuve : 3 échecs attendus) ; tests existants verts ; `test_input` : un plantage en Flânerie puis 38/38 ; écart 30 jours 1,47 % au plus contre I-01-03 ; 4 règles du contrôle du code actives, 0 échec | `rapports/journaux_I-01-04/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0107`, T-INT-09 (`determinisme_30j.gd` dans deux processus + `compare_determinisme.py`), contre-épreuve sur l'ancien code, comparaison 30 jours (2 passages), 14 tests existants, `test_phase3b` répété 3 fois sur chaque version, contrôles C-07 et C-12 (intervention I-01-07) | `test_i0107` 9/9 ; T-INT-09 sans image : identiques (2 fois), ancien code : différents (missions) ; avec 5 images par jour : différents (attendu) ; tests existants verts sauf `test_phase3b` (24/26 ; 2 échecs sur 3 répétitions, contre 0 sur 3 avant : il voyait toujours la même ville) ; `test_input` 38/38 ; écart 30 jours 3,63 % contre I-01-04 ; 6 règles actives, 0 échec | `rapports/journaux_I-01-07/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_phase3b` à graine fixée : graines 77, 4242, 1234, 2027, 5 (une fois chacune), puis 4242 ×4 et 77 ×2, un passage à la fois (avenant I-01-07) | 11 passages : taxis 11/11 ; bus 9/11 (échecs sur 77 et 4242, qui réussissent à d'autres passages) ; graine retenue 4242 | `rapports/journaux_I-01-07/phase3b_graine/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_phase3b` avec observation du bus prolongée (30 s au plus), 6 passages un à la fois ; sonde temporaire des bus et des abandons, 3 passages (avenant I-01-07) | 2 réussites sur 6 ; bus en mouvement normal ; voyageurs qui renoncent après 1 h de jeu contre un bus toutes les 6 h environ (3 abandons pour 1 montée) | `rapports/journaux_I-01-07/phase3b_bus/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_phase3b` avec montée vérifiée dans des conditions maîtrisées : 7 passages (graine 4242), contre-épreuve avec bus à 0 place, graines 77 et 1234 (avenant I-01-07) | 7/7 à 26/26 ; contre-épreuve : échec attendu (0 montée) ; graine 1234 : 26/26 ; graine 77 : bus OK, taxis en échec (0 affiché) ; taxis 19/19 sur l'ensemble des passages à graine 4242 | `rapports/journaux_I-01-07/phase3b_montee/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0105` (T-INT-10, INV-10, INV-12, cascades, × 8), contre-épreuve (livraison « tout le jour même »), `journal_30j.gd` sur l'ancien et le nouveau code, T-INT-09, 15 tests existants, `test_input`, contrôle du code (intervention I-01-05) | `test_i0105` 22/22 ; contre-épreuve : 3 échecs attendus ; journal identique à l'octet ; T-INT-09 identiques ; tests existants verts (`test_phase3b` 26/26) ; `test_input` 38/38 ; `_end_of_day` 19,2 ms ; 6 règles actives, 0 échec | `rapports/journaux_I-01-05/` |
| 11 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0106` (T-GOV-06, INV-05), `budget_62j.gd` sur l'ancien et le nouveau code, contre-épreuve C-01, T-INT-09, 16 tests existants, `test_input`, `test_phase45` répété (nouveau ×4, avant I-01-06 ×6, avant I-01-07 ×3) et sonde sur 6 graines (intervention I-01-06) | `test_i0106` 23/23 ; bilan identique à l'octet sur 62 jours ; C-01 détecte l'écriture ajoutée ; T-INT-09 identiques ; tests verts sauf `test_phase45` 28/29 (défaut du test antérieur : 1/4 en échec, 4/6 avant I-01-06, 0/3 avant I-01-07 ; valeur foncière bornée à 0 mal reconstruite) ; `test_input` 38/38 ; `_end_of_day` 19,3 ms ; 7 règles actives, 0 échec | `rapports/journaux_I-01-06/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_phase45` avec une case de valeur foncière > 0 : 8 passages un à la fois ; deux contre-épreuves sur la formule de criminalité du jeu, puis jeu rétabli (avenant I-01-06) | 8/8 à 29/29 ; contre-épreuve éclairage 0,25 → 0,20 : sans effet (case éclairée) ; contre-épreuve constante 0,42 → 0,40 : échec attendu | `rapports/journaux_I-01-06/phase45_case/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0108` (T-SAV-01 à 07, 12 à 14, S9, P7-D4), journal 30 jours et budget 62 jours sur ancien et nouveau code (sauvegarde de format 10, puis après passage par le format 11), 13 tests existants, T-INT-09, `test_input`, contrôle du code (intervention I-01-08) | `test_i0108` 35/35 ; journal et budget identiques à l'octet (4 comparaisons) ; tests existants verts sauf `test_i0103` 10/15, `test_i0104` 16/17, `test_i0105` 21/22, `test_phase45` 28/29 (contrôles du format 10, décision D-1) ; T-INT-09 identiques hors `meta.saved_*` ; `test_input` 38/38 ; contrôle du code 0 échec après correction C-10 | `rapports/journaux_I-01-08/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Tests adaptés au format 11 (décision D-1 A) : `test_i0103`, `test_i0104`, `test_i0105`, `test_phase45`, `compare_determinisme.py` ; puis série complète (18 tests, T-INT-09, `test_input`, contrôle du code), un test à la fois | Tests adaptés 15/15, 17/17, 22/22, 29/29, T-INT-09 identiques ; série verte ; `test_input` : plantage connu en fin de pause (3e fois, même message), 38/38 relancé seul ; contrôle du code 0 échec | `rapports/journaux_I-01-08/tests_adaptes/`, `rapports/journaux_I-01-09/serie_apres_I-01-08/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | I-01-09 étape 1 (accesseur `is_abandoned`) : journal 30 jours, budget 62 jours et état complet après 30 jours sur le code I-01-08 et le nouveau code ; `test_phase2`, `test_etat`, contrôle du code | Journal et budget identiques à l'octet, état complet identique ; `test_etat` vert ; `test_phase2` 17/18 : défaut de I-01-08 (employeurs démolis), voir ligne suivante | `rapports/journaux_I-01-09/accesseur/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Correctif I-01-08 (employeur démoli juste avant la sauvegarde) : sonde sur le nouveau code et contre-épreuve sur l'ancien, `test_i0108`, `test_phase2` ×3, `test_etat`, `test_compat`, `test_i0104`, `test_menages`, T-INT-09, contrôle du code | Sonde : 379 personnes concernées, rechargement accepté sans réparation (avant : 13 % réparées, chargement refusé) ; 35/35, 18/18 ×3, verts ; T-INT-09 identiques (et identiques à l'étape 1) ; 0 échec | `rapports/journaux_I-01-09/correctif_I-01-08/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | I-01-09 règles (D-3 A) : `test_i0109` (T-LOG-07 partie dynamique, T-LOG-13, critère du premier jour, condamnation, `damage`, sauvegarde des statuts) et contre-épreuve ; série complète (T-LOG-14) ; journal 30 jours et budget 62 jours contre le code d'avant les règles ; `test_phase2` et `test_i0104` modifiés lancés hors du projet (propositions) | `test_i0109` 20/20, contre-épreuve 19/20 ; série verte sauf `test_i0104` 16/17 (aucune disparition en 360 jours sans l'ancienne boucle de déclin) et `test_phase2` arrêté sur `bad` ; journal et budget identiques à l'octet ; propositions : `test_phase2` 18/18, `test_i0104` 17/17 ; contrôle du code 9 règles, 0 échec | `rapports/journaux_I-01-09/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Tests adaptés (décisions D-5 A et D-6 A) : `test_i0104`, `test_phase2`, contrôle du code | 17/17, 18/18, 9 règles et 0 échec | `rapports/journaux_I-01-09/tests_adaptes/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0110` (T-MOB-12 : 1 000 tirages d'accident pendant que le trafic roule) et contre-épreuve (publication coupée) ; série complète ; `test_input` et `test_phase3` relancés seuls (intervention I-01-10) | `test_i0110` 8/8, contre-épreuve 4 échecs ; série verte sauf `test_phase3` 17/19 (1 employeur trop plein, déjà vu en I-01-07 ; relancé seul 19/19 trois fois) et `test_input` planté en Flânerie (4e fois, même message ; relancé 38/38) ; T-INT-09 identiques ; contrôle du code 10 règles, 0 échec | `rapports/journaux_I-01-10/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0111` (T-SAV-15) et contre-épreuve (rotation cassée, sauvegarde au chargement) ; `test_i0111_fenetre` (T-PERF-07) sans affichage, 3 journées puis 9 journées en alternance, et sous écran virtuel (intervention I-01-11) | `test_i0111` 25/25, contre-épreuve 9 échecs ; sans affichage : une journée isolée −10,7 % (écart naturel −28 %), puis 9 journées 8/8 (+1,2 %) ; sous écran virtuel : rendu logiciel à 1 image par seconde, congestion non mesurable ainsi | `rapports/journaux_I-01-11/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète un test à la fois (21 tests, T-INT-09, `test_input`, `test_i0111_fenetre` sans affichage et sous écran virtuel, contrôle du code) (intervention I-01-11) | Tout vert (`test_phase3` 19/19, `test_input` 38/38 du premier coup, fenêtre sans affichage 8/8 à −6,3 %), sauf `test_i0111_fenetre` sous écran virtuel : charge −48 %, 10,9 images par seconde et temps de jeu × 0,55 fenêtre réduite (dessins forcés) | `rapports/journaux_I-01-11/serie/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Sondes des dessins forcés (comptes, piles, par nœud, moteur seul) ; après correction (3D désactivée fenêtre réduite) : `test_i0111_fenetre` sous écran virtuel et sans affichage, `test_i0111`, `test_ui`, `test_ui_rapide`, contrôle du code ; sonde du pas du trafic à 60 et 20 images par seconde (intervention I-01-11) | 5 dessins en 15 s malgré la coupure, 0 avec le moteur seul ; après correction : écran virtuel 7/7 (20 images par seconde, × 0,999, −96 %) ; sans affichage 7/8 (congestion +19,4 %, décision D-7) ; `test_i0111` 25/25 ; `test_ui` 264 boutons, aucun sans action ; contrôle du code 10 règles, 0 échec ; trafic 10 calculs par seconde, pas 0,100 s dans les deux états ; un plantage connu au démarrage d'une sonde | `rapports/journaux_I-01-11/sonde_dessins_forces/`, `apres_correctif/`, `pas_trafic/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Lot L1 : invariants sur les sauvegardes (ville_3, 6 et 8 au format 10 ; 35 jours ; format 11 ; sauvegarde automatique) | 27/27 ; les 9 invariants actifs tiennent à chaque étape et chaque jour | `rapports/journaux_I-01-11/lot_L1/` |
| 12 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0111_fenetre` sans affichage modifié selon la décision D-7 A (cadence et pas du trafic à ± 1 %, congestion notée sans verdict), puis contre-épreuve (9 calculs par seconde imposés fenêtre réduite, 3 journées) ; contrôle du code (intervention I-01-11) | 9/9 : 9,997 contre 10,000 calculs par seconde (−0,03 %), pas 0,1000 s (−0,02 %), congestion notée −12,1 % ; contre-épreuve 2 échecs (−10,05 %, +11,16 %) ; contrôle du code 10 règles, 0 échec | `rapports/journaux_I-01-11/decision_D7/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0108` (contrôle rapide), puis `test_i0201` (T-DEM-03, T-DEM-06, T-DEM-12, tirage D-8 A, format 11 sans dates, réparation, absence de vieillissement, arrivées) et contre-épreuve (3 défauts volontaires) ; règle C-13 et sa contre-épreuve (intervention I-02-01) | `test_i0108` 35/35 ; `test_i0201` 24/24 au premier passage ; contre-épreuve : 3 échecs, chacun au bon endroit ; C-13 repère l'écriture interdite | `rapports/journaux_I-02-01/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète, un test à la fois (22 tests, T-INT-09, `test_input`, `test_i0111_fenetre` sans affichage et sous écran virtuel, contrôle du code) (intervention I-02-01) | Tout vert : i0201 24/24, phase 3 19/19, T-INT-09 identiques, fenêtre 9/9 et 7/7, contrôle du code 11 règles et 0 échec, `test_audit` `_end_of_day` 19,9 ms ; sauf `test_input` : plantage `propagate_notification()` au démarrage | `rapports/journaux_I-02-01/serie/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_input` relancé 2 fois avec le nouveau code et 2 fois avec l'ancien (étiquette `avant-I-02-01`) ; même partie de 30 jours (`determinisme_30j`) avec l'ancien et le nouveau code, comparée hors nouveaux champs (intervention I-02-01) | `test_input` : plantage connu à chaque passage (nouveau code : 2 fois en Flânerie après 36 contrôles ; ancien code : au démarrage, puis après 35 contrôles) ; comparaison ancien/nouveau : IDENTIQUES (argent 457 499,58, 2 937 personnes, 1 313 ménages) | `rapports/journaux_I-02-01/serie/`, `comportement/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0202` (migration étape 5 sur `ville_6`, `ville_8` et une grande ville ; T-DEM-10 avec 3 paires alternées ; fusion ; expulsion ; T-DEM-06 ; T-DEM-07 / INV-01 sur 100 jours), `test_menages` adapté (D-12 A), règle C-05 active ; contre-épreuve (3 défauts) (intervention I-02-02) | `test_i0202` 19/19 ; `ville_6` : population 4 003 pour 4 001 ; INV-01 vrai 100 jours sur 100 ; contre-épreuve : 3 défauts repérés au bon endroit, dont (b) suivi d'une erreur de script du test ; C-05 repère l'écriture | `rapports/journaux_I-02-02/serie/`, `contre_epreuve/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète un test à la fois, dans une copie dont les tests portent les retouches D-13 (23 tests, T-INT-09, `test_i0111_fenetre` sans affichage et sous écran virtuel, `test_input`, contrôle du code) ; relancée après les correctifs 8a02c92 et c416405 (intervention I-02-02) | Vert, sauf : `test_phase3` 17/19 (employeurs trop pleins : 2 échecs sur 20 passages, 0 sur 9 avec l'ancien code) ; `test_phase45` 27/29 une fois sur sept ; `test_input` : plantage connu ; `test_audit` `_end_of_day` 21,3 ms ; avant le correctif c416405, `test_i0111` 24/25 | `rapports/journaux_I-02-02/serie/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `ville_8` chargée puis 30 jours, 2 passages avec l'ancien code (`avant-I-02-02`) et 2 avec le nouveau, 12 indicateurs comparés jour par jour à ± 1 % (intervention I-02-02) | Premier passage de chaque code : tous à ± 1 % (population, ménages et emplois identiques, argent 455 516,73 / 455 516,72) ; second passage du nouveau code : même baisse de satisfaction relevée un jour plus tôt (11,6 points ce jour-là) | `rapports/journaux_I-02-02/comportement/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Retouches D-13 A appliquées dans le projet (16 fichiers de tests), puis `test_menages` et `test_i0108` dans le projet ; contrôle du code (intervention I-02-02) | `test_menages` 20/20, `test_i0108` 35/35, contrôle du code 12 règles et 0 échec | `rapports/journaux_I-02-02/D-13/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0203` (T-DEM-08, `q(a)`, fécondité, T-DEM-17 ; T-DEM-04, D-14, D-15 ; T-OBL-01 avec T-DEM-01, 02, 03 ; INV-01 ; §C.4 bis, T-DEM-18 ; T-DEM-13 ; sauvegarde ; ménages pondérés ; T-DEM-16 ; T-DEM-09 sur pyramide stationnaire), 4 passages sans défaut ; contre-épreuve (3 défauts), défaut c relancé après renfort de T-DEM-02 (intervention I-02-03) | `test_i0203` 35/38 à chaque passage : T-DEM-13 5,0 à 5,6 ms ramenés à 10 000 (2 ms visés), T-DEM-09 natalité 2,9 ‰ et mortalité 13,1 à 13,6 ‰ ; T-DEM-15 non exécuté ; contre-épreuve : a et b repérés au bon endroit, c repéré seulement après le renfort | `rapports/journaux_I-02-03/garde/`, `contre_epreuve/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète un test à la fois, dans le projet, tests existants inchangés (24 tests), puis T-INT-09, `test_i0111_fenetre` sans affichage et sous écran virtuel, `test_input`, contrôle du code ; `test_i0105` et `test_i0203` relancés après la garde « jour déjà traité » (intervention I-02-03) | Vert, sauf : `test_i0102` 11/15 (ordre sans « démographie », D-19) ; `test_i0105` 21/22 avant la garde, 22/22 après ; `test_i0201` 23/24 (D-18) ; `test_input` : plantage connu ; `test_audit` `_end_of_day` 23,2 ms ; T-INT-09 IDENTIQUES ; fenêtre 9/9 et 7/7 ; contrôle du code 13 règles, 0 échec | `rapports/journaux_I-02-03/serie/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Retouche D-18 A de `test_i0201` appliquée dans le projet ; retouche proposée D-19 de `test_i0102` essayée dans une copie, 4 passages (intervention I-02-03) | `test_i0201` 24/24 (503 passages d'âge conformes) ; `test_i0102` : 14/15 avec la seule liste (fin de mois), puis 14/15 (T-PERF-02, image à 6,66 ms), 15/15 et 15/15 avec les 3 lignes | `rapports/journaux_I-02-03/retouches/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Après validation : D-19 A appliquée à `test_i0102`, D-20 A à T-DEM-09 dans `test_i0203` (mortalité sur 18 jours, naissances de la 1ʳᵉ année) ; les deux tests dans le projet (intervention I-02-03) | `test_i0102` 15/15 (T-PERF-02 6,01 ms) ; `test_i0203` 37/38 : mortalité sur 18 jours 12,3 ‰, 39 naissances pour 42,2 attendues ; seul T-DEM-13 en échec (5,11 ms, laissé ouvert par D-21 A) | `rapports/journaux_I-02-03/validation/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Nouveau `test_i0204` (fonctions ; T-OBL-02 ; échecs de départ ; T-DEM-11 et D-25 ; séparation, recomposition, 6 membres, partenaire venu d'ailleurs ; INV-01 et INV-02 sur 60 jours ; séparations, couples de même sexe ; événements ; sauvegarde ; D-26 sur ménages pondérés ; §E.2), 4 passages journalisés ; contre-épreuve (3 défauts) ; `test_i0203` avec T-DEM-09 sur 72 jours remis (D-20 A), 4 passages ; sonde des deux chargements (I-02-03 et I-02-04) ; sonde des intervalles de tirage dans une copie (intervention I-02-04) | `test_i0204` 30/30 (T-DEM-13 mesuré 19,1 à 21,3 ms à 10 000) ; contre-épreuve : 3 défauts repérés au bon endroit ; `test_i0203` 35 ou 36/40 : D-14 A en échec (D-28), deux chargements 2 échecs sur 4 (D-29, défaut antérieur), natalité 72 jours 5,1 à 5,5 ‰ et mortalité 12,9 à 13,4 ‰ (D-30), T-DEM-13 18,4 à 19,9 ms (D-31) ; intervalles de tirage irréguliers pour les personnes qui changent de ménage (D-32) | `rapports/journaux_I-02-04/mise_au_point/`, `passages_i0203/`, `contre_epreuve/`, `chargement/`, `tirages/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète un test à la fois, dans le projet (25 tests, dont `test_i0204`), puis T-INT-09, `test_i0111_fenetre` sans affichage et sous écran virtuel, `test_input`, contrôle du code ; partie 1 arrêtée une fois pendant `test_i0107` puis reprise (intervention I-02-04) | Vert, sauf `test_i0203` 35/40 ; `test_audit` `_end_of_day` 22,2 ms ; T-INT-09 IDENTIQUES ; fenêtre 9/9 et 7/7 ; `test_input` 38/38 (sans le plantage connu) ; contrôle du code 13 règles, 0 échec ; aucune erreur de script | `rapports/journaux_I-02-04/serie/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Après validation : D-28 A appliquée au contrôle D-14 A de `test_i0203`, test dans le projet (intervention I-02-04) | `test_i0203` 37/40 : D-14 A réussi (termes nouveaux à 0 ce jour-là) ; échecs connus T-DEM-13 21,3 ms (D-31) et T-DEM-09 sur 72 jours, natalité 5,3 ‰, mortalité 13,2 ‰ (D-30) | `rapports/journaux_I-02-04/validation/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Audit, sans code modifié : `sonde_pause.gd` (arbre en pause : deux chargements dans le même processus, chargement après une autre ville, continuer contre recharger) et `sonde_fuite.gd` (arbre actif), une sonde à la fois ; essais E1 et E2 dans une copie du projet (intervention I-02-04b) | Sans correction : deux processus neufs identiques ; même processus, 1 340 écarts au jour +2 ; après une autre ville, 1 352. E1 : 34 écarts après une autre ville. E2 : 0 écart dans les 3 cas, sauf l'heure d'une ligne du journal (`_hour`). Jour d'horloge sauté après chargement (T-INT-09 joue 29 jours) | `rapports/journaux_I-02-04b/audit/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Nouveau `test_i0204b` (D-35 horloge calée et aucun jour sauté ; D-34 interpellations à 0 ; D-36 restes remis ; D-33 deux chargements dans le même processus et chargement après une autre ville, 6 relevés), avant puis après D-39 A, 4 passages ; contre-épreuve à 4 défauts dans une copie (intervention I-02-04b) | Avant D-39 : 7/8 (trajet moyen, vitesse du trafic de la ville d'avant). Après : 8/8 sur 4 passages. Contre-épreuve : 5, 2, 4 et 1 échec, les 4 défauts repérés | `rapports/journaux_I-02-04b/mise_au_point/`, `validation/`, `contre_epreuve/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète un test à la fois, dans le projet (26 tests, dont `test_i0204b`), puis T-INT-09, `test_i0111_fenetre` sans affichage et sous écran virtuel, `test_input`, contrôle du code (intervention I-02-04b) | Vert, sauf `test_i0203` 37/40 (échecs connus : T-DEM-13 18,6 ms, D-31 ; T-DEM-09 sur 72 jours, natalité 5,5 ‰ et mortalité 13,2 ‰, D-30) ; T-INT-09 IDENTIQUES sur 30 jours (29 avant, D-35) ; fenêtre 9/9 et 7/7 ; `test_input` 38/38 ; `_end_of_day` 24,4 ms ; 13 règles actives, 0 échec | `rapports/journaux_I-02-04b/serie/` |
| 13 déc. 2026 | — | Validation d'I-02-04b par le propriétaire (aucun test relancé) | Validée ; étiquette `I-02-04b` | `rapports/I-02-04b_RAPPORT.md` §15 |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Audit, sans code modifié, une sonde à la fois dans une copie : coût par poste (`sonde_cout.gd`), coût par tranche et en jeu à × 8 (`sonde_tranches.gd`, 6 variantes), T-INT-09 contre le code actuel (4 tranches, 5 étapes), intervalles de tirage (`sonde_tirages.gd`) (intervention I-02-04c) | 19,4 ms par jour à 10 000 ; relevé puis 4 tranches : 3 à 3,5 ms par étape en moyenne, 5,3 ms au plus ; plus longue étape de démographie en jeu 7,98 → 2,6 à 4,3 ms ; IDENTIQUES au code actuel sur 30 jours ; intervalles irréguliers 562 → 173 ; étape « missions » à 42 ms une fois sur deux | `rapports/journaux_I-02-04c/audit/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | T-INT-09 après D-40 A contre le code d'avant ; nouveau `test_i0204c` (étapes, relevé et tranches, ancien traitement en un passage, désordre et doublons, D-41, coût D-42), 2 passages ; contre-épreuve à 5 défauts dans une copie (intervention I-02-04c) | D-40 : IDENTIQUES sur 30 jours. Essai 1 : 12/15 (départ forcé sans logement, test corrigé avant tout passage retenu). Essai 2 : 15/15. Contre-épreuve : 7, 2, 2, 4 et 1 échec, les 5 défauts repérés | `rapports/journaux_I-02-04c/realisation/`, `mise_au_point/`, `contre_epreuve/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète un test à la fois, dans le projet (27 tests, dont `test_i0204c`), puis T-INT-09, `test_i0111_fenetre` sans affichage et sous écran virtuel, `test_input`, contrôle du code ; T-DEM-13 avant/après en alternance dans une copie ; essai de D-44 A dans une copie (intervention I-02-04c) | Vert, sauf `test_i0102` 11/15 (liste des étapes du jour → D-44) et `test_i0203` 38/40 (échecs connus : T-DEM-13 23,7 ms ; natalité 5,7 ‰) ; `test_i0204c` 15/15 ; T-INT-09 IDENTIQUES ; fenêtre 9/9 et 7/7 ; `test_input` 38/38 ; 0 échec au contrôle du code ; démographie à ×8 7,05 → 2,1 ms ; T-DEM-13 avant 17,45 et 16,76 ms, après 21,71 et 17,89 ms ; D-44 A dans la copie : `test_i0102` 15/15, T-PERF-02 5,89 ms | `rapports/journaux_I-02-04c/serie/`, `mesure_T-DEM-13/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Validation d'I-02-04c ; D-44 A appliquée à `test_i0102`, relancé seul dans le projet | `test_i0102` 15/15, T-PERF-02 5,74 ms ; étiquette `I-02-04c` | `rapports/journaux_I-02-04c/validation/` |
| 13 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Audit, sans code modifié, une sonde à la fois dans une copie : 60 jours à × 8 (`sonde_flux.gd`) pour le code actuel et 3 réglages de 05_01 §C.7 ; départs pour chômage avec bâtiments d'emploi fermés (`sonde_chomage.gd`, moitié puis 9 sur 10) (intervention I-02-05) | Jour 60 : code actuel 9 070 ; dossier 2 217 (−76 %) ; libres × 0,04, 120 au plus 6 979 (−23 %) ; logements × 0,04, 120 au plus 8 954 (−1,3 %) ; 43 % des ménages dans un bâtiment sous 0,25 ; étape « arrivées » 14,5 ms ; « missions » 38,5 ms ; chômage : 0 départ (moitié fermée), 14 à 15 par jour et plafond atteint (9 sur 10) | `rapports/journaux_I-02-05/audit/` |
| 15 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Nouveau `test_i0205`, 3 essais ; contre-épreuve à 5 défauts dans une copie (intervention I-02-05) | Essai 1 : 27/30 (erreurs du test, corrigées avant tout passage retenu) ; essais 2 et 3 : 30/30. Contre-épreuve : 3, 1, 5, 2 et 2 échecs, les 5 défauts repérés | `rapports/journaux_I-02-05/mise_au_point/`, `contre_epreuve/` |
| 15 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série complète un test à la fois, dans le projet (28 tests), puis tests relancés seuls après 3 correctifs ; T-INT-09, `test_i0111_fenetre`, `test_input` (projet et copie, code d'avant et nouveau), contrôle du code (intervention I-02-05) | Partie 1 : vert sauf `test_i0105` (erreur, mémoire du bus → D-52), `test_i0111` 24/25 (corrigé : 25/25), `test_i0203` 12/13, `test_i0204` 29/30, `test_i0205` 29/30 (contrôle corrigé) ; après correctifs : `test_i0203` 36/40 (D-53, D-54, T-DEM-13, T-DEM-09), `test_i0204` 29/30 (D-53 ; T-OBL-02 une fois sur deux), `test_i0204b` 8/8, `test_i0204c` 15/15. T-INT-09 IDENTIQUES ; fenêtre 9/9 et 7/7 ; contrôle du code 0 échec ; `test_input` : plantage connu, 1 fois sur 2 aussi avec le code d'avant | `rapports/journaux_I-02-05/serie_2_diagnostic/`, `mise_au_point/`, `serie/` |
| 15 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Garde-fou de croissance `sonde_croissance.gd` dans une copie (ville de l'audit, graine 77) : ×8 (colonnes fausses, puis arrêté), ×20 5 min, ×40 2 min (intervention I-02-05) | ×20 : 8 982 habitants au jour 51 pour 9 072 logements (audit : 9 070 au jour 60 ; borne 7 710), 4 117 ménages arrivés, 62 départs (séparation, placement), aucun jour débordé ; ×40 : 8 525 au jour 41 (−1,1 % contre ×20) ; arrivées 4/4 jusqu'à 7,6 ms | `rapports/journaux_I-02-05/realisation/` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Première série du lot L3 (essais 1 et 2), un test à la fois ; essai 2 arrêté (code modifié pendant la série) | Diagnostic seulement : régression `test_i0109` (corrigée, D-87 A), embauche non déterministe (corrigée, D-88 A), erreurs des tests du lot (corrigées) | `rapports/journaux_L3/serie/essai_1/`, `essai_2/`, `diagnostic/` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série finale du lot L3, code figé en 4e621d5 : 5 tests du lot, 28 tests existants, T-INT-09, `test_i0111_fenetre` ×40 sans affichage et avec écran virtuel, `test_input`, contrôle du code | Tests du lot : `test_i0301` 21/21, `test_i0302` 11/13, `test_i0303` 15/15, `test_i0304` 12/13, `test_i0305` 4/4. Existants : 22 sans échec ; `test_i0105` 22/23, `test_i0201` 23/24, `test_i0203` (pondérés, T-DEM-13, T-DEM-09), `test_i0204` 29/30, `test_i0205` 29/30, `test_menages` 18/20 (hypothèses rendues fausses par le lot, rapport L3 §4). T-INT-09 IDENTIQUES ; fenêtre ×40 8/9 (T-PERF-07 sans valeur à ×40) ; plantage connu `propagate_notification()` sous écran virtuel ; contrôle du code 13 règles, 0 échec ; `_end_of_day` 83 ms dans `test_audit` | `rapports/journaux_L3/serie/` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Sonde `sonde_fin_de_jour.gd` (ville de `test_audit`, 31 jours), pas un test | Fin de journée en régime établi 41 à 43 ms (économie 17 ms, ménages 16 ms ; recrutement 2,4 ms, captation 1,3 ms) | `rapports/journaux_L3/diagnostic/sonde_fin_de_jour.log` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | `test_i0302`, `test_i0304` (tests du lot) et `test_menages` (T-ECO-16) corrigés, relancés un à la fois, code du jeu inchangé | 13/13, 12/12, 20/20 | `rapports/journaux_L3/relance/` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Sonde `sonde_ponderes.gd` (pas un test) : ménages pondérés après fusion, plafond d'agents 500, 200, 100 | 5, 5 et 2 ménages pondérés : baisser le plafond ne suffit pas pour `test_i0203` et `test_i0204` | `rapports/journaux_L3/diagnostic/sonde_ponderes.log` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Sonde `sonde_ponderes.gd` avec l'aide de l'option A de `test_i0203` et `test_i0204` (pas un test) | 15 ménages pondérés fabriqués, 19 en tout ; population 4 030 → 4 030 ; INV-01 juste | `rapports/journaux_L3/diagnostic/sonde_ponderes_option_A.log` |
| 16 déc. 2026 | PC du propriétaire, i5-9300H, GTX 1050 Ti, Windows, Godot 4.7.2 | Série complète (33 tests) par `MENU_TESTS.bat`, version `L3b` | 26 sans échec, dont les 5 tests adaptés et les 4 tests du lot sur 5 ; échecs : `test_i0301` T-ECO-13 (postes ouverts recalculés au chargement : défaut de sauvegarde du lot), `test_i0202` T-DEM-10 (taille des ménages 2,2 % pour 2 %), `test_i0203` 35/40 (T-DEM-04 ×2, D-15 A, T-DEM-13 51 ms, T-DEM-09 3,4 ‰), `test_i0204c` D-42 (6,12 ms pour 6), `test_i0205` §K (plafond non atteint le 3e jour), `test_phase3` (employeurs après rechargement 2530/2554) ; `_end_of_day` 138,7 ms | `rapports/journaux_L3/pc_proprietaire_serie/` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Première série du lot L4, code figé en d635b4d, un test à la fois (37 tests) | 21 sans échec, 16 avec échecs ; défauts du lot corrigés en I-04-05 (D-122 A à D-126 A) ; `test_audit` 171 ms | `rapports/journaux_L4/serie_1/` |
| 16 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Seconde série du lot L4, code figé en f1788bf, un test à la fois ; arrêtée par le propriétaire après 34 tests sur 37 | 22 sans échec (dont `test_i0401` 14/14, `test_i0403` 9/9, `test_i0404` 15/15, `test_phase2` 18/18, `test_i0111` 25/25, `test_i0204c` 15/15) ; `test_i0402` 13/14 (T-LOG-01, défaut du test) ; `test_i0204b` 7/8 (défaut probable du lot) ; autres échecs : rapport du lot L4 §4 | `rapports/journaux_L4/serie_2/` |
| 19 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Série finale du lot 5+, code figé en 9e6f18f (I-09-04), un test à la fois (57 tests) ; tests adaptés rejoués (D-280 à D-284) ; bisection de `test_i0204` | 45 sans échec ; adaptés : `test_i0102` 15/15, `test_phase3` 19/19, `test_i0302` 12/13, `test_i0502` 12/12, `test_i0203` 37/41 ; au hasard : `test_i0706`, `test_i0305` réussis au second passage ; anciens (L4) : `test_i0204c`, `test_i0205`, `test_i0302` T-ECO-11, `test_phase3b`, `test_phase45` ; régression `test_i0204` 28/30 introduite par I-06-01 ; `test_audit` fin de journée 164,9 ms | `rapports/journaux_L5P/serie/` |
| 19 déc. 2026 | PC du propriétaire, i5-9300H, GTX 1050 Ti, Godot 4.7.2 | Menu, choix N (lot 5+), code d3050ce | 20 sur 28 sans échec ; `test_i0804` et `test_i0706` lisent les réglages du joueur ; T-SER-07, T-SOC-12, T-ENV-13 au-delà du seuil de temps ; `test_audit` fin de journée 291,7 ms ; `test_i0302` T-ECO-11 et `test_phase3b` taxis (connus) | `rapports/journaux_L5P/pc_2026-12-19_1911/` |
| 19 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | I-09-05 : `test_i0204` (3 passages), `test_i0203` | `test_i0204` 30/30 ×3 ; `test_i0203` 38/41 (T-DEM-09 ×2 et T-DEM-13, connus) | `rapports/journaux_L5P/I-09-05/` |
| 20 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Taille de carte (branche `taille-carte`) : `outils/sondes/sonde_taille.gd` en 64, 96 et 128 (nouvelle partie, ville automatique, 1 jour, sauvegarde, retour en 64, rechargement) ; `journal_30j` et `budget_62j` sur l'ancien code (main, bdb32d2) et le nouveau ; `test_i0108`, `test_i0111`, `test_etat`, `test_compat` | Sondes : 0 erreur de script aux trois tailles, rechargement à la bonne taille ; journal et budget identiques à l'octet ; 35/35, 25/25, 10/10, chargement de l'emplacement 3 réussi ; série complète non relancée | `rapports/journaux_taille/` |
| 20 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Prototype de planète (branche `planete`) : `test_planete` (géométrie, adresses, graine, descente orbite → sol et retour) et contre-épreuve (adresse faussée d'une demi-case) ; aller-retour menu → planète → menu ; captures niveaux 5 et 8 | 22/22 ; contre-épreuve : 1 échec attendu (2 661 adresses fausses sur 3 000) ; aller-retour sans erreur ; une tuile ≈ 1 ms ici, au plus 743 tuiles affichées au sol (L = 8) ; fluidité à mesurer sur le PC | `rapports/journaux_planete/`, `rapports/planche_planete.png` |
| 20 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Fonder une ville sur la planète (branche `planete`) : `test_fonder` et contre-épreuve (terrain inversé), parcours planète → bouton → partie (`sonde_fonder_parcours`), `journal_30j` et `budget_62j` comparés à main, `test_i0108`, `test_i0111`, `test_etat`, `test_compat`, `test_planete`, `controle_code.py` ; captures | 23/23 ; contre-épreuve : 1 échec attendu (7 506 cases fausses) ; parcours réussi (taille 96) ; journal et budget identiques à l'octet ; 35/35, 25/25, 10/10, emplacement 3 chargé, 22/22 ; contrôle : C-14 seul en échec (déjà connu, `dispatch.gd:233`). Constat : sous écran virtuel, le jeu laissé au repos sur le menu principal plante (« propagate_notification », signal 11), aussi sur main : captures faites menu fermé | `rapports/journaux_fonder/`, `rapports/planche_fonder.png` |
| 20 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Plusieurs villes et retour à la planète (branche `planete`) : `test_villes` et contre-épreuve (rattrapage retiré à l'entrée), `journal_30j` et `budget_62j` comparés à main, `test_fonder`, `test_planete`, `test_i0108`, `test_i0111`, `test_etat`, `test_compat`, `controle_code.py` ; capture | 25/25 ; contre-épreuve : 1 échec attendu (0 jour rattrapé au lieu de 5) ; journal et budget identiques à l'octet ; 23/23, 22/22, 35/35, 25/25, 10/10, emplacement 3 chargé ; contrôle : C-14 seul (déjà connu) | `rapports/journaux_villes/`, `rapports/planete_ville.png` |
| 20 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Routes et échanges entre villes (branche `planete`) : `test_echanges` (règles : distance, coût, refus, répartition, argent conservé, accueil ; parcours : route construite depuis la planète, coût prélevé, électricité et eau importées, achats de biens et de nourriture, crédit de la ville vendeuse, ménage parti vers la ville reliée, crédit encaissé à l'ouverture) et contre-épreuve (import d'électricité et d'eau retiré), `journal_30j` et `budget_62j` comparés à main, `test_villes`, `test_fonder`, `test_planete`, `test_i0108`, `test_i0111`, `test_etat`, `test_compat`, `controle_code.py` ; captures | 43/43 ; contre-épreuve : 1 échec attendu (aucun bâtiment alimenté) ; journal et budget identiques à l'octet ; 25/25, 23/23, 22/22, 35/35, 25/25, 10/10, emplacement 3 chargé ; contrôle : C-14 seul (déjà connu) | `rapports/journaux_echanges/`, `rapports/planete_routes.png` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Système planétaire (branche `systeme`) : `test_systeme`, `test_planete`, `test_fonder` (attente « adresse du carré » mise à jour : `genre` et `systeme` ajoutés), `test_villes`, `test_echanges` (ces cinq tests lancés en parallèle, un dossier de données chacun), `journal_30j` et `budget_62j` comparés à main, `test_i0108`, `test_i0111`, `test_etat`, `test_compat`, `controle_code.py` ; captures. Après la dernière retouche (longueur de la queue des comètes), seuls `test_systeme` et les captures ont été relancés | 54/54, 22/22, 23/23, 25/25, 43/43 ; journal et budget identiques à l'octet ; 35/35, 25/25, `test_etat` et `test_compat` : code de sortie 0 ; contrôle : C-14 seul (déjà connu) ; pas de contre-épreuve ; fluidité non mesurée sur le PC | `rapports/journaux_systeme/`, `rapports/systeme_planetaire.png` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Mode « Système solaire » (branche `solaire`) : `test_solaire`, `test_systeme`, `test_planete`, `test_fonder`, `test_villes`, `test_echanges`, `test_i0108`, `test_i0111`, `test_etat`, `test_compat`, `journal_30j` et `budget_62j` comparés à main, relief et couleurs des planètes d'avant comparés à main (9 600 points, 6 graines, 4 genres), `controle_code.py`, captures (dont le menu principal). Tests lancés jusqu'à 4 en parallèle, un dossier de données chacun | 30/30, 54/54, 22/22, 23/23, 25/25, 43/43, 35/35, 25/25, codes de sortie 0 ; journal et budget identiques à l'octet (premier passage sans valeur : sauvegarde de référence absente du dossier isolé, relancé avec) ; 0 différence ; C-14 seul (déjà connu) ; pas de contre-épreuve ; menu PowerShell et fluidité non vérifiés ici | `rapports/journaux_solaire/`, `rapports/systeme_solaire.png` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Date réelle et rotation (branche `ephemerides`) : mêmes tests que la ligne précédente, `test_solaire` complété (17 vérifications) ; positions, axes et rotations comparés hors du jeu à astronomy-engine et à ephem (Titan) ; `controle_code.py` ; 12 captures | `test_solaire` 46/46, `test_systeme` 54/54, `test_planete` 22/22, `test_fonder` 23/23, `test_villes` 25/25, `test_echanges` 43/43, `test_i0108` 35/35, `test_i0111` 25/25, `test_etat` et `test_compat` code 0 ; journal et budget identiques à l'octet ; 0 différence sur 9 600 points ; écarts : planètes ≤ 0,14°, Lune 0,03°, sol de la Terre 0,003°, lunes de Jupiter ≤ 2,8°, Titan ≤ 8° jusqu'en 2039 (référence en désaccord ensuite), Triton non comparé ; C-14 seul (déjà connu) ; fluidité non vérifiée ici | `rapports/journaux_ephemerides/`, `rapports/systeme_solaire_date_reelle.png` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Un seul chargement de la planète à la ville (branche `chargement`) : défaut reproduit sur l'ancien code puis mesuré sur le nouveau (sonde image par image, fonder et entrer) ; `test_fonder` complété (4 vérifications) ; mêmes autres tests que la ligne précédente, `journal_30j`, `budget_62j`, `controle_code.py` | Avant : 2 écrans et le menu visible ; après : 1 écran, jamais le menu, même relief, mêmes routes, même argent ; `test_fonder` 27/27 (premier passage 26/27 : attente fausse du test sur la carte du menu) ; `test_villes` 25/25, `test_echanges` 43/43, `test_solaire` 46/46, `test_systeme` 54/54, `test_planete` 22/22, `test_i0108` 35/35, `test_i0111` 25/25, `test_etat` et `test_compat` code 0 ; journal et budget identiques à l'octet ; C-14 seul (déjà connu) | `rapports/journaux_chargement/` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Rendu de la Terre (branche `rendu-terre`) : `test_solaire` complété (9 vérifications), mêmes autres tests que la ligne précédente, relief et couleurs du jeu comparés à main (9 600 points), 21 captures dont 6 villes d'essai de populations différentes | `test_solaire` 55/55, `test_fonder` 27/27, `test_villes` 25/25, `test_echanges` 43/43, `test_systeme` 54/54, `test_planete` 22/22, `test_i0108` 35/35, `test_i0111` 25/25, `test_etat` et `test_compat` code 0 ; journal et budget identiques à l'octet ; 0 différence ; C-14 seul (déjà connu) ; fluidité non vérifiée ici | `rapports/journaux_rendu_terre/`, `rapports/rendu_terre.png` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Cartes réelles et nuages (branche `planetes-reelles`) : tests lancés puis **interrompus avant la fin** | Terminés : `test_fonder` 27/27, `test_villes` 25/25, `test_systeme` 54/54, `test_planete` 22/22, `test_i0108` 35/35, `test_etat` et `test_compat` code 0, journal et budget identiques, 0 différence sur 9 600 points. `test_solaire` : erreur de lecture (variable en double dans le test), corrigée, **non rejoué**. **Non exécutés** : `test_echanges`, `test_i0111`, contrôle du code. Fluidité non vérifiée | `rapports/planetes_reelles.png`, `rapports/terre_nuages.png` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Sol réel et terraformation (branche `sol-reel`) ; rejoue aussi les tests interrompus de `planetes-reelles` | `test_sol_reel` 27/27 (nouveau), `test_solaire` 59/59, `test_echanges` 43/43, `test_i0111` 25/25, `test_fonder` 27/27, `test_villes` 25/25, `test_systeme` 54/54, `test_planete` 22/22, `test_i0108` 35/35, `test_etat` et `test_compat` code 0, journal et budget identiques, 0 différence sur 9 600 points ; ancien sol : 0 différence sur 12 000 points. Contrôle du code : C-14 seul (connu). Seuil du test des nuages fixé après mesure : bords nets 192 sur l'ancienne image, 0 sur la nouvelle. Fluidité non vérifiée | `rapports/journaux_sol_reel/`, `rapports/sol_reel.png`, `rapports/villes_terraformation.png` |
| 22 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Construire sur les reliefs (branche `relief`) | `test_relief` 21/21 (nouveau) ; `test_echanges` 43, `test_villes` 25, `test_fonder` 27, `test_systeme` 54, `test_planete` 22, `test_sol_reel` 27, `test_solaire` 59, `test_i0108` 35, `test_i0111` 25, `test_phase2` 18, `test_phase3` 19, `test_phase3b` 26, `test_phase45` 29, `test_i0402` 14, `test_i0703` 18, `test_i0705` 28, `test_i0801` 30, `test_i0601` 13, `test_i0602` 16 : aucun échec ; `test_etat` et `test_compat` code 0 ; journal et budget identiques ; 0 différence sur 9 600 points ; contrôle du code : C-14 seul (connu). `test_input` : 23 réussis, 15 échecs, les mêmes sur la version d'avant (il lui faut un vrai écran). Fluidité non vérifiée | `rapports/journaux_relief/`, `rapports/relief.png` |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Zoom sans chargement, étape 1 (branche `zoom-continu`) | `test_descente` 19/19 (nouveau) ; `test_relief` 21, `test_echanges` 43, `test_villes` 25, `test_fonder` 27, `test_systeme` 54, `test_planete` 22, `test_sol_reel` 27, `test_solaire` 59, `test_i0108` 35, `test_i0111` 25, `test_phase2` 18, `test_phase3` 19, `test_phase3b` 26, `test_phase45` 29, `test_i0402` 14, `test_i0703` 18, `test_i0705` 28, `test_i0801` 30, `test_i0601` 13, `test_i0602` 16 : aucun échec ; `test_etat` et `test_compat` code 0 ; journal et budget identiques ; 0 différence sur 9 600 points ; C-14 seul (connu). `test_phase45` échouait par moments, avant comme après cette branche (accident cherché la nuit avec 20 essais ; commissariat parfois à plus de 40 s) : essais portés à 600, attente à 90 s. Fluidité et mémoire vidéo non vérifiées sur une vraie carte graphique | `rapports/journaux_zoom_continu/`, `rapports/zoom_continu.png` |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Zoom sans chargement, étape 2 (branche `raccord-vues`) | `test_descente` 26/26 (7 contrôles de raccord ajoutés) ; `test_fonder` 27 (attendu adapté : carte à l'endroit), `test_villes` 25, `test_echanges` 43, `test_systeme` 54, `test_planete` 22, `test_sol_reel` 27, `test_solaire` 59, `test_relief` 21, `test_i0108` 35, `test_i0111` 25, `test_phase3b` 26, `test_phase45` 29, `test_i0402` 14, `test_i0705` 28, `test_i0801` 30, `test_i0601` 13, `test_i0602` 16 : aucun échec ; `test_etat` et `test_compat` code 0 ; journal et budget identiques ; 0 différence sur 9 600 points ; C-14 seul (connu). Échecs intermittents dans la série : `test_phase2` (logement social ; reproduit sur l'ancienne version, 2 fois sur 21, quand le seul immeuble social est plein), `test_i0703` (fête, bibliothèque ; reproduits sur l'ancienne version), `test_phase3` (un bâtiment trop plein ; 1 fois sur 10, non reproduit sur 9 essais de l'ancienne version, cause non établie). Tests non modifiés | `rapports/journaux_raccord/`, `rapports/raccord_vues.png` |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Zoom sans chargement, étape 3 (branche `remontee`) | `test_remontee` (nouveau) 24/24 : planète générée, Terre, ville en miroir ; 23/23 à 900 bâtiments (avant l'ajout du contrôle de rotation) ; `test_descente` 26, `test_fonder` 27, `test_villes` 25, `test_echanges` 43, `test_systeme` 54, `test_planete` 22, `test_sol_reel` 27, `test_solaire` 59, `test_relief` 21, `test_i0108` 35, `test_i0111` 25, `test_phase2` 18, `test_phase3` 19, `test_phase45` 29, `test_i0705` 28, `test_i0801` 30, `test_i0601` 13, `test_i0602` 16 : aucun échec ; `test_etat` et `test_compat` code 0 ; journal et budget identiques ; 0 différence sur 9 600 points ; C-14 seul (connu). Échecs intermittents : `test_i0703` (fête ; déjà connu), `test_i0402` (T-LOG-08 ; série 1 échec, puis nouvelle version 1 fois sur 3, ancienne version 3 fois sur 3), `test_phase3b` (taxis ; série 1 échec, puis 1 fois sur 2 sur chaque version). Tests non modifiés | `rapports/journaux_remontee/`, `rapports/remontee.png` |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Menu des tests et dossier de test à part (branche `main`) : les dix tests du choix T lancés avec de fausses villes de joueur (Lune, Mars, Terre, planètes 5151 et 6161) ; contre-épreuve avec l'ancien `test_sol_reel` | `test_planete` 22, `test_fonder` 27, `test_villes` 25, `test_echanges` 43, `test_systeme` 54, `test_solaire` 59, `test_sol_reel` 27, `test_relief` 21, `test_descente` 26, `test_remontee` 24 : aucun échec, villes du joueur intactes ; ancienne version : villes du joueur modifiées. Menu : listes, fins de ligne et encodage contrôlés, non lancé sous Windows | — |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Version `cite-baseline_v1.0-optimisation` (branche `optimisation`) : série de 69 tests, `journal_30j`, `budget_62j`, comparaison de sauvegardes, relances sur l'ancienne et la nouvelle version | `test_optimisation` (nouveau) 24/24, `test_i0111` 25/25 ; journal et budget identiques, 0 différence sur 9 600 points ; sauvegardes identiques à l'octet près (35 jours ; 30 jours avec ménages pondérés). Échecs aussi présents sur l'ancienne version : `test_i0203`, `test_i0205`, `test_i0302`, `test_i0204c` (D-42), `test_phase3b` (taxis). Intermittents expliqués : `test_i0202`, `test_i0603`. `test_input` : plantage connu en Flânerie. Non terminés (arrêt demandé) : `test_i0111_fenetre`, relance de `test_input`, `controle_code.py` | `rapports/V1_OPTIMISATION_RAPPORT.md` |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Zoom conduit par le joueur (branche `zoom-joueur`) : tests de la planète, série habituelle, `journal_30j`, `budget_62j`, comparaison de sauvegardes ; variantes Terre, ancienne ville en miroir et ville de 900 bâtiments ; captures avec rendu logiciel | `test_zoom_joueur` (nouveau) 11/11, `test_descente` 37/37 et `test_remontee` 27/27 (réécrits pour la nouvelle règle, variantes comprises), `test_villes` 25, `test_fonder` 27, `test_echanges` 43, `test_systeme` 54, `test_solaire` 59, `test_planete` 22, `test_sol_reel` 27, `test_relief` 21, `test_optimisation` 24 : aucun échec ; journal, budget et sauvegardes identiques. Résultat variable d'un lancement à l'autre, ancienne version comprise : `test_i0703`. `test_i0705` : un échec, puis 28/28 aux deux versions. `controle_code.py` : C-14, déjà connu | `10_PLANETE_ZOOM_CONTINU.md` §18 |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Interface et écran d'accueil (branche `interface`) : nouveaux tests, tests de la planète, série habituelle, `journal_30j`, `budget_62j`, comparaison de sauvegardes ; captures avec rendu logiciel à 1024 × 576, 1280 × 720 et 1366 × 768 ; parcours filmé de la Lune au quartier | `test_interface` (nouveau) 60/60 en quatre parties, `test_accueil` (nouveau) 37/37 en deux parties, `test_fonder` 27, `test_villes` 25, `test_echanges` 43, `test_systeme` 54, `test_planete` 22, `test_sol_reel` 27, `test_solaire` 59, `test_relief` 21, `test_remontee` 27, `test_optimisation` 24, `test_i0111` 25 : aucun échec ; journal, budget et sauvegardes identiques. `test_phase3b` 26. Résultat variable : `test_i0402` (T-LOG-01 ou T-LOG-08), 4 lancements sur 16 avec un échec, exactement comme sur la version d'avant l'interface (4 sur 16). `controle_code.py` : C-14, déjà connu. Avec fenêtre : `test_ui` 23 captures sans erreur ; `test_input` 36 contrôles réussis, 0 échec, puis plantage du pilote graphique logiciel en Flânerie, le même que sur la version d'avant ; sans fenêtre, 38/38. Deux rendus logiciels lancés ensemble font planter ce pilote : les lancer un par un. | `11_INTERFACE.md` |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Style « Orbite » (branche `orbite`) : nouveau test, tests de l'interface et de la planète, série habituelle, `journal_30j`, `budget_62j`, comparaison de sauvegardes ; images avec rendu logiciel à 1600 × 900, 1280 × 720, 1024 × 576 et 800 × 600 | `test_orbite` (nouveau) 65/65 en deux parties, `test_interface` 60/60 en quatre parties, `test_accueil` 37/37 en deux parties, `test_fonder` 27, `test_villes` 25, `test_echanges` 43, `test_systeme` 54, `test_planete` 22, `test_sol_reel` 27, `test_solaire` 59, `test_relief` 21, `test_descente` 37, `test_remontee` 27, `test_zoom_joueur` 11, `test_optimisation` 24, `test_i0108` 35, `test_i0111` 25, `test_phase2` 18, `test_phase3b` 26, `test_phase45` 29, `test_i0402` 14, `test_i0703` 18, `test_i0705` 28, `test_i0801` 30, `test_i0601` 13, `test_i0602` 16, `test_input` 38/38 (sans affichage, à 960 × 540) : aucun échec ; `test_etat` et `test_compat` code 0 ; journal, budget et sauvegardes identiques. Résultat variable : `test_phase3` (voitures arrivées, bâtiments trop pleins), 1 lancement sur 11 avec un échec, contre 3 sur 10 sur la version d'avant Orbite. `controle_code.py` : C-14, déjà connu | `11_INTERFACE.md` §6 |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Écran de jeu « Cadran » et Gestion « Cockpit » (branche `cadran-cockpit`) : deux nouveaux tests, série complète, `journal_30j`, `budget_62j`, comparaison de la planète ; chaque test en échec relancé sur la version d'avant (aabea6b) ; onze défauts mis exprès dans une copie ; images avec rendu logiciel à 1600 × 900, 1280 × 720 et 1024 × 700 | `test_cockpit` (nouveau) 124/124, `test_cadran` (nouveau) 37/37, `test_interface` 67/67 en quatre parties, `test_orbite` 65/65, `test_accueil` 37/37, `test_input` 38/38, `test_i0204b` 8/8, `test_v11_simulation` : cinq villes sur 360 jours, une par lancement, aucun échec ; journal et budget identiques, 0 différence sur 9 600 points ; les onze défauts sont tous vus. `test_ui` : 239 boutons, aucun sans action ; avec une fenêtre, 23 images sans erreur. Échecs présents aussi sur la version d'avant : `test_i0203`, `test_i0204c` (D-42), `test_i0205`, `test_i0302`, `test_i0702` (T-SOC-12, vitesse), `test_phase3b` (taxis), `test_i0301` (T-ECO-13 : postes ouverts non sauvegardés, défaut noté le 16 déc. ; 12 fois sur 26 avant, 12 sur 19 après), `test_i0602` (T-MOB-02, aucune personne sans voiture dans le tirage ; 1 fois sur 20 avant, 1 sur 21 après), `test_i0203` T-DEM-04 (l'entreprise tirée embauche ; 4 fois sur 12 avant, 3 sur 12 après). `test_perf`, seul : T-PERF-01 25,1 ms (22,4 avant), T-PERF-04 43,6 ms (41,8), T-PERF-08 pire page 65,2 ms (117,8) ; ces trois seuils étaient déjà dépassés. `controle_code.py` : C-14, déjà connu. Non concluant : `test_i0111_fenetre`, arrêté par sa limite de 500 s (0,3 image par seconde sans carte graphique). Non fait : fluidité et mémoire vidéo sur une vraie carte graphique, menu Windows | `11_INTERFACE.md` §7 à §10, `rapports/cadran_cockpit.png` |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Age Of Serenity, catégorie « Défense » : un nouveau test, essais de l'interface et des services, `journal_30j` et `budget_62j` comparés à CITÉ (4b7fa2f) ; trois défauts mis exprès dans une copie ; images avec rendu logiciel | `test_defense` (nouveau) 20/20, `test_cockpit` 124/124, `test_cadran` 37/37, `test_interface` 68/68 en quatre parties, `test_orbite` 65/65, `test_accueil` 37/37, `test_input` 38/38, `test_i0501` 5/5, `test_i0504` 12/12, `test_i0505` 12/12, `test_compat` et `test_ui` (en fenêtre, 247 boutons, aucun sans action) terminés sans erreur ; `budget_62j` identique ; `journal_30j` identique sauf deux annonces de palier qui citent l'Arsenal, le Fort et le Poste radar ; `test_i0703` échoue de temps en temps, comme sur CITÉ (2 fois sur 10 ici, 3 fois sur 10 sur CITÉ) ; les trois défauts détectés ; contrôles du code : 1 échec déjà connu (C-14). Non vérifié : fluidité et mémoire vidéo sur carte graphique, menu de tests Windows, longue série de villes sur 360 jours |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Zoom rapide (Age Of Serenity) : deux nouveaux tests, série habituelle, `journal_30j`, `budget_62j`, empreinte du sol, six défauts mis exprès dans des copies, huit allers-retours de suite, images avec rendu logiciel avant et après un aller-retour | `test_memoire` (nouveau) 27/27 et `test_approche` (nouveau) 25/25, en deux parties chacun ; `test_descente` 38, `test_remontee` 27, `test_zoom_joueur` 11, `test_villes` 25, `test_echanges` 43, `test_fonder` 27, `test_planete` 22, `test_systeme` 54, `test_solaire` 59, `test_sol_reel` 27, `test_relief` 21, `test_optimisation` 24, `test_cadran` 37, `test_cockpit` 124, `test_orbite` 65, `test_accueil` 37, `test_interface` 59, `test_defense` 20, `test_i0108` 35, `test_i0111` 25, `test_phase2` 18, `test_phase3` 19, `test_phase45` 29, `test_i0703` 18, `test_i0801` 30, `test_i0601` 13, `test_i0602` 16 : aucun échec ; `test_etat` et `test_compat` code 0 ; journal et budget identiques. `test_i0402` 14. Empreinte de dix cartes identique (7 557 lignes). Les six défauts sont vus. Un échec chacun, présent aussi sur la version d'avant dans CITÉ : `test_phase3b` (taxis), `test_i0705` (durée d'un calcul, machine chargée). `controle_code.py` : C-14, déjà connu | `10_PLANETE_ZOOM_CONTINU.md` §18 |
| 23 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Blender 5.3.1 (module Python), Godot 4.7.2 | Modèles 3D par âge (Age Of Serenity, lot d'essai) : contrôles du générateur (palette, terrain, triangles), trois défauts mis exprès dans une copie, deux générations comparées, import dans un projet Godot jetable, images avec rendu logiciel de près, de loin et avec une autre couleur de joueur | 23 modèles, 0 anomalie ; les trois défauts sont signalés et le script finit en erreur ; 46 fichiers sur 46 chargés avec textures et couleur du joueur, 0 erreur ; mêmes points et mêmes matières d'une génération à l'autre, 433 triangles sur 78 690 découpés autrement ; défaut trouvé et corrigé : bandeau du joueur caché sur le dôme de l'Âge XI. Le code du jeu n'a pas changé : ses tests n'ont pas été relancés. Coût dans le jeu et rendu sur le PC du propriétaire : **non mesurés** |
| 24 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Âge I : le camp de 8 personnes (Age Of Serenity) : nouveau test avec de vrais événements de souris et de clavier, treize défauts mis exprès dans des copies, départ essayé sur quinze cartes, essais de l'interface et de l'accueil, images avec rendu logiciel (jour, nuit, coupe, chasse, pêche, accueil) | `test_camp` (nouveau) 73/73 ; les treize défauts sont vus ; quinze départs jouables ; `test_interface` 68/68 en quatre parties, `test_orbite` 65/65 et `test_accueil` 37/37 (adaptés au septième bouton), `test_cadran` 37/37, `test_input` 38/38. Coût des scripts du camp : environ 0,4 ms par image ; enregistrement 16 ms, une fois par jour du jeu. `controle_code.py` : C-14, déjà connu. Non vérifié : fluidité et mémoire vidéo sur une vraie carte graphique | `docs/AGE_OF_SERENITY.md` §8 |
| 24 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Âge I : 19 évolutions et 12 bâtiments (Age Of Serenity) : nouveau test en cinq parties, dont une compare le jeu à `docs/ARBRE_DES_AGES.md` ; seize défauts mis exprès dans des copies ; quatre parties complètes jouées par le programme ; un camp enregistré par la version précédente (9091d0d) ; pente essayée sur douze cartes ; essais voisins ; images avec rendu logiciel | `test_age1` (nouveau) 124/124, `test_camp` 73/73, `test_interface` 68/68 en quatre parties, `test_orbite` 65/65, `test_accueil` 37/37, `test_cadran` 37/37, `test_input` 38/38. Quatorze défauts vus du premier coup ; le test, renforcé, voit aussi les deux autres (coins fermés, ralliement). Conditions de l'Âge II remplies en 12,5 à 14,9 min. Ancien camp repris à l'identique. Défauts trouvés et corrigés : bâtisseur bloqué entre deux abris serrés, bête près de la caméra visée à la place du décor, silhouette ocre dessinée sur la chèvre menée. Scripts par image : 0,6 ms avec 8 personnes, 2,5 ms avec 60 ; un bâtiment posé 2,4 ms au plus, une personne qui arrive 3,5 ms. `test_interface`, `test_orbite`, `test_cadran` et `test_input` ont été passés avant les deux dernières retouches d'affichage du camp. Non vérifié : fluidité et mémoire vidéo sur une vraie carte graphique | `docs/AGE_OF_SERENITY.md` §9 |
| 24 déc. 2026 | Machine de travail, 4 cœurs, sans carte graphique, Godot 4.7.2 | Musiques, thème de chaque âge, accueil, Cadran du camp, Gestion « Carte vivante » (Age Of Serenity) : quatre nouveaux tests, tests de l'interface, du camp et de l'Âge I ; 35 défauts mis exprès dans des copies (16 sur la Gestion, 16 sur l'Âge I, 3 sur les thèmes) ; images avec rendu logiciel à 1920 × 1080, dont les deux écrans aux douze âges | `test_musique` 130, `test_themes` 73, `test_vivante` 146 (remplace `test_cockpit`), `test_gestion_camp` 58, `test_interface` 96 en six parties, `test_accueil` 39, `test_cadran` 37, `test_orbite` 64, `test_input` 38, `test_defense` 20, `test_i0102` 15, `test_camp` 73, `test_age1` 130 : aucun échec. Les 35 défauts sont vus. `controle_code.py` : une règle sur treize en échec, C-14, déjà connue (`dispatch.gd`). `journal_30j` et `budget_62j` identiques à la référence du 23 décembre ; `test_fonder` 27, `test_planete` 22, `test_i0108` 35, `test_memoire` 27 après correction du test : il n'attendait pas la fin d'un fondu de 0,7 s et échouait déjà sur 63be138. `test_perf`, lancé avec deux autres tests : T-PERF-01 18,3 ms, T-PERF-04 38,8 ms, T-PERF-08 pire page 52,1 ms, toujours au-dessus de leurs seuils, sous les valeurs du 23 décembre ; comparaison directe avec la version d'avant interrompue. Défauts trouvés et corrigés : petite carte sur une option à une taille de fenêtre, services oubliés dans le compte d'un quartier, icônes illisibles sur les thèmes clairs, « Rechercher » coupé aux Âges VI et VII, moral coupé en haut de l'écran mais arrondi dans la Gestion (1 % contre 2 %). `test_run` jusqu'au bout ; `test_ui` : 233 boutons, aucun sans action, 23 captures relues. **Point ouvert, antérieur** : avec la carte graphique simulée de cette machine, le jeu s'arrête parfois dans les premières secondes de l'accueil. Mesuré une fois sur deux sur 75aa990 comme sur cette version ; la lecture hors limites a lieu dans un calcul de couleur (`llvmpipe`). Origine non établie, Terrain3D suspecté ; à surveiller sur le PC du propriétaire. **Non vérifiables ici** : fluidité et mémoire vidéo sur une carte graphique, écoute de la musique |

---

## 9. Points de décision

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P8-D1** | Outil de test | A : garder la forme des tests existants (scripts `SceneTree` sans affichage, `check`), sans dépendance ; B : ajouter un module de test externe | **A** : aucune installation, même lancement que les 12 tests actuels, déjà éprouvé |
| **P8-D2** | Condition de livraison d'un lot | A : tests du lot + 12 tests existants + invariants + contrôles du code (§7) ; B : tests du lot seulement | **A** : c'est la seule protection contre les régressions entre lots |
| **P8-D3** | Nombre de graines des tests de simulation | A : 5 graines ; B : 1 graine | **A** : une seule graine peut masquer une instabilité ; le coût reste dans les séquences de 10 minutes |

**Décidé le 10 décembre 2026 : P8-D1 A, P8-D2 A, P8-D3 A (recommandations retenues). Phase validée le 10 décembre 2026.**
