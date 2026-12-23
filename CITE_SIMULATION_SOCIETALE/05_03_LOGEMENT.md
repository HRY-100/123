# CITÉ — Phase 5.3 : Logement et conditions de vie

Rédigé le 9 décembre 2026. Base : révision 17, phases 1 à 4, 5.1 et 5.2 validées.
- **D2** : `hp` est la seule source de l'état physique ; un statut d'occupation ; `bad` dérivé puis retiré.
- **D3** : les ménages d'abord.
- **P5.1-D1** : 1 an démographique = 3 jours de jeu.
- **P5.2** : budget complet du ménage, impayés.

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante.
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

**Temps.**
- **Mois de jeu (30 jours)** : loyers, baux, aides, impayés.
- **Années démographiques (3 jours)** : durées vécues par les personnes, par exemple le temps passé à la rue.

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Parc | Un bâtiment résidentiel = un bloc de places : `_capacity = étages × w × d × 6` personnes (`citizens.gd:225`) | Pas de logements distincts (LOG-01) |
| Occupation | `_home_n[id]` (agents logés) ; part des groupes `_grp_share` (`citizens.gd:527`) | Pas de statut vacant par logement (LOG-05) ; « logements occupés % » global (`game_scene.gd:1356`) |
| Loyer | `rent_for(g, b, n)` (`households.gd:159`) : `RENT_BASE × (0,7 + 0,15 n) × (0,6 + 0,9 × foncier) × GEN_RENT`, × 0,5 en logement social | Recalculé chaque jour : pas de bail (LOG-03) |
| Taux d'effort | `effort` (`households.gd:178`) ; seuils `EFFORT_HIGH` 0,33, `EFFORT_MOVE` 0,40, `EFFORT_LEAVE` 0,60 (l. 36-38) | Correct (LOG-04) |
| Recherche | `_find_home(n, p, exclude, max_rent)` (`citizens.gd:269`) : 12 tirages, place libre, loyer ≤ plafond, le moins cher ; logement social d'abord pour les profils éligibles | Critères : taille et prix seulement (LOG-13) |
| Déménagement | `_daily_moves` (`citizens.gd:325`), `consider_move` (l. 347), `_move_household` (l. 301) | Motif unique : taux d'effort |
| Logement social | `b.soc`, basculé par `city_life.gd:150-156` ; `SOCIAL_RENT` 0,5 ; profils éligibles `SOCIAL_PROFILES` (`households.gd:34-35`) | Éligibilité par profil, pas par revenu |
| État physique | `bad` (`_degrade`, `city_life.gd:176` ; remis à 0 si satisfaction > 0,4, l. 285-289) **et** `hp` / `soot` (`_hurt`, `_daily_wear`, `city_life.gd:699, 714`) | Doublon (A3, LOG-07) ; quatre chemins de dégradation (phase 3, §6) |
| Expulsion | `evict` (`citizens.gd:189`) : relogement en ville ou départ ; `_evict` (`city_build.gd:810`) ajoute `n × 0,5` à `_homeless` | Les ménages expulsés ne deviennent pas des sans-abri suivis |
| Sans-abrisme | `_homeless` flottant, formule sur le chômage (`_monthly_precarity`, `city_life.gd:537-543`) ; foyers `S_SHELTER` (`SHELTER_CAP` 150, `city_data.gd:412`) ; soupes populaires `S_SOUP` ; campements (`_place_camps`, `city_life.gd:622`) | Agrégat sans lien avec les ménages (LOG-11) |
| Valeur foncière | `_fx_land` (`city_life.gd:1214`) : couvertures, pollution, bruit, bus | Pas de terme de demande (cahier des charges §4 : « pas de hausse automatique sans demande ») |
| Demande résidentielle | `_demand[Z_RES]` (`city_life.gd:88`) : emplois, satisfaction, logements vides | Agrégée, non issue des ménages qui cherchent (LOG-02) |
| Aides au logement | — | Absentes (LOG-09) |
| Tests | test_phase2 (loyers, logement social, déménagements, expulsions), test_etat (PV), test_run | — |

---

## B. Objectifs fonctionnels

1. **Distinguer le bâtiment, ses logements et les ménages occupants** (cahier des charges §4).
2. **Chaque logement** a une taille, une capacité, une qualité, un statut, un loyer, un entretien et un emplacement.
3. **Un ménage occupe un seul logement.** Un ménage pondéré de poids `w` occupe `w` logements identiques (D3).
4. **Recherche multicritère** : prix, qualité, temps de trajet, écoles, sécurité, environnement. Le logement social est accordé sous **plafond de ressources**.
5. **Bail** : le loyer est fixé à l'entrée, puis révisé de façon plafonnée.
6. **État physique unique `hp` et statut d'occupation** (D2), avec des causes d'usure et d'entretien identifiées. `bad` disparaît.
7. **Parcours de précarité suivi par ménage** : difficulté, impayé, procédure, expulsion, hébergement, rue, relogement.
8. **Aides au logement** qui peuvent éviter un impayé.
9. **Valeur foncière** qui ne monte que s'il y a de la demande.
10. **La demande résidentielle vient des ménages en recherche.**

---

## C. Règles de simulation

### C.1 Logements [DÉC P5.3-D1]

- **Logements regroupés par type dans chaque bâtiment**, comme les postes (P5.2-D1) : un groupe = (bâtiment, type).
- **Types et capacités** [PI] :

| Type | Personnes « normales » | Surpeuplé au-delà de | Part de la capacité, génération 1 / 2 / 3 |
|---|---|---|---|
| Studio (T1) | 1–2 | 2 | 30 % / 25 % / 20 % |
| T2–T3 | 2–4 | 4 | 50 % / 50 % / 45 % |
| T4–T5 | 4–6 | 6 | 20 % / 25 % / 35 % |

- **Nombre de logements d'un bâtiment** : `étages × w × d × 2` [PI].
  - Avec une capacité moyenne d'environ 3 personnes par logement, cela retrouve à peu près la capacité actuelle (6 personnes par étage-case, `citizens.gd:225`). L'équilibre actuel est donc préservé.
- Les groupes de logements sont **calculés à partir de la géométrie et de la génération** (`floors`, `w`, `d`, `dens`) : ils ne sont pas sauvegardés (§L).
- **Logement social** : un bâtiment marqué `soc` (existant) a tous ses logements sociaux.

### C.2 Statut d'occupation (D2)

| Statut | Niveau | Condition | Effet |
|---|---|---|---|
| **Occupé** | bâtiment | au moins un logement occupé | — |
| **Vacant** | logement, puis bâtiment | logement sans occupant ; bâtiment entièrement vide | Pas de loyer ; vacance prolongée : pas d'entretien (§C.4) |
| **Abandonné** | bâtiment | vacant depuis plus de `ABANDON_DAYS` = 6 jours **et** `hp < 30` [PI] | Façade assombrie (effet visuel actuel de `bad = 3`, `city_life.gd:179-181`) ; plus proposé à la location |
| **Condamné** | bâtiment | `hp < 10`, ou décision municipale (5.8) | Évacuation (relogement ou précarité) ; démolition après `DEMOLISH_DAYS` = 6 jours [PI], ou effondrement à `hp = 0` (règle existante, `_daily_wear`, `city_life.gd:737-743`) |

- **Correspondance avec l'ancien `bad`**, pour la migration et la transition :
  - `bad ≥ 3` ↔ abandonné ;
  - `bad ≥ 6` ↔ condamné.
- **La remise à zéro de `bad` par la satisfaction est supprimée** (`city_life.gd:285-289`).
- **Un seul écrivain du statut** : `city_life.set_occupancy` (architecture §7.5).

### C.3 Qualité d'un logement

`qualité = clamp( 0,45 × hp/100 + 0,15 × génération/3 + 0,15 × réseaux + 0,10 × (1 − suie) + 0,15 × (1 − nuisances) , 0, 1)` [PI]

- **réseaux** : 1 si électricité **et** eau, 0,5 si l'un des deux, 0 sinon (`b.power`, `b.water`) ;
- **nuisances** : moyenne de la pollution et du bruit de la case (`_pollution`, `_noise`, lus par `_fx_land`).
- **Insalubre** si `hp < 40`, ou si le logement est sans eau ni électricité depuis plus de 2 jours [PI].
  - C'est un motif de départ (§C.6) et un risque sanitaire, transmis à 5.7 comme modulateur de maladie.

### C.4 État physique `hp` (D2) : usure et entretien

| Cause | Règle | Origine |
|---|---|---|
| Criminalité, maladie | Usure existante : `WEAR_CRIME` 0,12 et `WEAR_SICK` 0,08 PV par jour au maximum (`city_life.gd:692-693`) | conservée |
| Incendie | `_hurt` (`city_life.gd:699`) via `city_life.damage` ; plus d'incrément de `bad` dans `dispatch.gd:404` | architecture §7.8 |
| Âge | `WEAR_AGE` = 0,02 PV par jour [PI], soit environ 6 PV par an de jeu | nouveau |
| Vacance | `WEAR_VACANT` = 0,15 PV par jour au-delà de 3 jours de vacance totale [PI] | nouveau (remplace la dégradation directe par faillite, P5.2-D4) |
| **Entretien** | Réparation `REPAIR_PER_DAY` 0,4 PV par jour (`city_life.gd:694`), **seulement si** le taux d'occupation des logements est ≥ 50 % (le propriétaire finance par les loyers) ; logement social : seulement si le budget municipal du logement social est ≥ 80 % (grand livre) [PI] | modifiée (aujourd'hui : faible criminalité et réseaux) |
| Rénovation | Surélévation et rénovation existantes (`b.reno`, `city_life.gd:276-281`) : `hp` remis à 100 | conservée |

Des événements `logement_degrade` sont publiés quand `hp` franchit 60, 40 et 20.

### C.5 Loyers et baux

- **Loyer de marché d'un logement** = la formule existante `rent_for` (`households.gd:159`), avec la **taille du logement** à la place du nombre de personnes, et un facteur de qualité `0,8 + 0,4 × qualité` [PI].
- **Bail** : à l'entrée, le ménage signe au loyer de marché (`lease_rent`, `lease_day`).
- **Révision** à chaque clôture de mois : `lease_rent ← min(marché, lease_rent × 1,03)` [PI]. Si le marché baisse, le loyer suit à la baisse au plus de 3 %.
  - Inspiré du plafonnement réel des révisions par un indice ; la valeur 3 % est un paramètre de jeu.
  - Un événement `loyer_modifie` est publié par bâtiment, et non par ménage.
- **Logement social** : `SOCIAL_RENT` = 0,5 × marché (existant), révisé de 1 % au plus par mois [PI].

### C.6 Recherche et attribution

- **Qui cherche** : arrivants (5.1), ménages issus d'une décohabitation, d'un couple ou d'une séparation (5.1), et ménages qui déménagent. Les motifs de déménagement sont :
  - taux d'effort > `EFFORT_MOVE` (existant) ;
  - surpeuplement ;
  - logement insalubre ;
  - trajet > 60 min pour un actif (5.2) ;
  - écart de qualité important à loyer comparable (probabilité 0,05 par an [PI]).
- **Candidats** : 12 bâtiments tirés au sort, comme aujourd'hui (`_find_home`), parmi ceux qui ont un logement vacant du **bon type** (capacité ≥ taille du ménage, et pas plus de deux types au-dessus), avec un loyer ≤ `revenu × EFFORT_MOVE`.
- **Score** [PI] :

```
score = − 2,0 × (loyer ÷ revenu)
        + 1,0 × qualité
        − 1,0 × (temps de trajet moyen des actifs ÷ 60 min)     # durées existantes, citizens._minutes
        + 0,6 × couverture scolaire (si enfants)                # _cov, conçu en 5.4
        + 0,6 × (1 − criminalité de la case)                    # _crime
        + 0,4 × (1 − nuisances)
        + 0,3 × (même quartier qu'avant)                        # attache au quartier
```

- **Le meilleur score l'emporte.** Sans candidat, le ménage reste où il est (s'il a un logement) ou devient « en recherche » (arrivant : il n'entre pas ; ménage issu d'une séparation : hébergé, §C.8).
- **Logement social** : accessible si le revenu par unité de consommation est inférieur à `PLAFOND_SOCIAL` = 1 600 € par mois [PI]. Le logement social est essayé en premier, comme aujourd'hui.
  - Cela **remplace** l'éligibilité par profil (`SOCIAL_PROFILES`, `households.gd:35`), qui ne sert plus qu'aux profils d'arrivée.

### C.7 Aides au logement

- **Aide mensuelle** = `clamp(loyer − 0,25 × revenu, 0, 0,6 × loyer)` [PI], pour un revenu par unité de consommation < `PLAFOND_AIDE` = 1 400 € [PI].
- **Versée** au ménage (réduit son taux d'effort) et **payée par le grand livre**, catégorie « aides au logement ». La part réellement municipale se règle en 5.4.
- **Recalculée** à chaque clôture de mois et à chaque changement de revenu ou de logement.

### C.8 Parcours de précarité (états du ménage)

```mermaid
stateDiagram-v2
  [*] --> Normal
  Normal --> Difficulte : effort > 0,33 ou dette > 0
  Difficulte --> Normal : effort ≤ 0,33 et dette = 0
  Difficulte --> Impaye : loyer non payé (épargne épuisée)
  Impaye --> Difficulte : arriérés remboursés
  Impaye --> Procedure : arriérés ≥ 3 mois de loyer
  Procedure --> Difficulte : arriérés < 1 mois (aide, emploi)
  Procedure --> Expulse : 1 mois de jeu en procédure
  Expulse --> Reloge : logement abordable trouvé (social d'abord)
  Expulse --> Heberge : place en foyer ou hébergé par un tiers
  Expulse --> Rue : rien
  Heberge --> Reloge : logement trouvé
  Heberge --> Rue : fin d'hébergement chez un tiers (1 an)
  Rue --> Heberge : place en foyer libérée
  Rue --> Reloge : logement social trouvé
  Rue --> [*] : départ de la ville (0,2 par an)
  Reloge --> Normal
```

[PI] :
- 3 mois d'arriérés et 1 mois de procédure ;
- hébergement par un tiers avec la probabilité 0,4 si un ménage de la ville a de la place ;
- fin d'hébergement par un tiers après 1 an démographique ;
- départ depuis la rue avec la probabilité 0,2 par an.

- **Places en foyer** : la capacité existante `SHELTER_CAP × niveau × budget` (`_update_street`, `city_life.gd:552`), attribuée par ancienneté à la rue.
- **Sans-abri** = **personnes des ménages à l'état « Rue »**. Elles comptent dans la population, sans logement et sans agent ; elles alimentent les campements existants (`_place_camps`). Le flottant `_homeless` et sa formule (`city_life.gd:542-543`) sont supprimés.
- **Lien avec 5.1 (P5.1-D2)** : les personnes à la rue sont exposées aux incidents « détresse à la rue ».

### C.9 Valeur foncière

- Formule existante `_fx_land` (`city_life.gd:1214`) conservée comme **valeur d'usage**.
- Terme de **tension** par quartier : `tension = clamp(ménages en recherche visant le quartier ÷ logements vacants du quartier, 0, 2)`.
- **Valeur foncière cible** = valeur d'usage × (0,85 + 0,15 × tension) [PI]. La valeur se déplace d'au plus **2 % par jour** vers la cible.
- Sans demande (tension ≈ 0), la valeur baisse jusqu'à 85 % de sa valeur d'usage. **Pas de hausse sans demande.**

### C.10 Demande résidentielle

- `_demand[Z_RES]` (`city_life.gd:88`) est remplacée par : `(ménages en recherche + demande d'arrivée du jour) ÷ max(20, logements vacants adaptés) − 1`, bornée entre −1 et 1 [PI].
- Elle reste lue par la croissance des zones (`_spawn_one`, `city_build.gd:621`).

---

## D. Données nécessaires

| Donnée | Niveau | Type | Nouveau ? |
|---|---|---|---|
| Groupes de logements : `n[3]`, `occ_w[3]` | bâtiment × type | entiers ; `n` calculé, `occ_w` recalculé à partir des ménages | oui |
| `occ` (statut d'occupation), `vacant_since`, `condemned_on` | bâtiment | uint8, int32, int32 | oui (D2) |
| `hp`, `soot` | bâtiment | float | existant |
| `bad` | bâtiment | — | **retiré** (migration) |
| `quality` | bâtiment | float | oui (recalculé) |
| `unit_type`, `lease_rent`, `lease_day` | ménage | uint8, float, int32 | oui |
| `housing_state`, `state_since`, `arrears` | ménage | uint8 (Normal … Rue), int32, float | oui |
| `aid` | ménage | float | oui (recalculé) |
| `land_target`, tension | quartier | float | oui (recalculé) |

---

## E. Structures et identifiants

- **Logement** = (identifiant stable du bâtiment, type). Pas d'identifiant propre par logement : les logements d'un même type dans un bâtiment sont **interchangeables** (P5.3-D1).
- **Ménage** : `home` (identifiant du bâtiment, existant, `households.gd:41`) + `unit_type`.
- **Contrôle** : pour chaque (bâtiment, type), Σ poids des ménages ≤ `n`.
- **Ménages sans logement** (« Hébergé » chez un tiers, « Rue ») : `home = −1`, ou l'identifiant du foyer pour « Hébergé » en foyer.

---

## F. Algorithmes et calculs

### F.1 Cadences (horloge)

| Traitement | Cadence | Priorité (architecture §6.2) |
|---|---|---|
| Usure, entretien, statuts, qualité | Jour | 10 (`_daily_wear`) |
| Paiement du loyer (1/30), arriérés, transitions de précarité | Jour | 30 (`citizens.on_day` → `households.compute`) |
| Recherche et déménagements | Jour, 1/3 des ménages (une fois par année démographique) | 30 (`_daily_moves`) |
| Révision des baux, aides | Mois | Clôture mensuelle |
| Tension et valeur foncière | Jour | 70 (indicateurs), lues le lendemain |
| Démolition des bâtiments condamnés | Jour | 10 |

Le passage de 1/30 à 1/3 des ménages par jour pour la recherche découle de P5.1-D1 : un ménage revoit sa situation une fois par an de sa vie.

### F.2 Coût estimé

- Groupes de logements : 3 par bâtiment résidentiel, recalculés quand la géométrie change.
- Recherches : 1/3 des ménages par jour, mais seuls ceux qui ont un motif font les 12 tirages.
- **Cible** : ≤ 2 ms par jour à 10 000 personnes, à mesurer en phase 7. La boucle de `consider_move` est déjà mesurée par `_prof_add("ménages (jour)")`, `citizens.gd:523`.

---

## G. Fonctions existantes à modifier

| Fonction | Fichier:ligne | Modification |
|---|---|---|
| `_capacity` | `citizens.gd:225` | Remplacée par les groupes de logements (§C.1) ; capacité = Σ des types |
| `_scan_homes` | `citizens.gd:253` | Liste les bâtiments ayant des logements vacants, par type ; exclut abandonnés et condamnés (au lieu de `bad ≥ 3`) |
| `_find_home` | `citizens.gd:269` | Score multicritère (§C.6) ; type de logement ; plafond de ressources pour le logement social |
| `_move_household` | `citizens.gd:301` | Libère et occupe des logements ; signe un bail |
| `consider_move`, `_daily_moves` | `citizens.gd:347, 325` | Motifs §C.6 ; 1/3 des ménages par jour |
| `evict` | `citizens.gd:189` | Ménages sans solution : état « Expulsé » (§C.8) au lieu d'un retrait ; plus de groupes (`_grp_share`) |
| `_evict` | `city_build.gd:810` | Ne touche plus `_residents` ni `_homeless` (5.1) |
| `rent_for` | `households.gd:159` | Taille du logement et qualité ; utilisé pour le loyer de marché |
| `effort`, `compute` | `households.gd:178, 183` | Loyer du bail moins l'aide ; paiement quotidien ; arriérés ; états |
| `social_ok` | `households.gd:174` | Plafond de ressources |
| `_degrade` | `city_life.gd:176` | **Retirée** (D2) ; abandon et démolition découlent de §C.2 |
| `_month_update`, l. 276-289 | `city_life.gd:223` | Retirer la dégradation et la réparation de `bad` liées à la satisfaction |
| `_daily_wear` | `city_life.gd:714` | Ajouter âge, vacance, entretien conditionnel (§C.4) ; statuts (§C.2) |
| `_monthly_precarity`, `_update_street` | `city_life.gd:537, 552` | Sans-abri = ménages à l'état « Rue » ; foyers attribués aux ménages |
| `_fx_land` | `city_life.gd:1214` | Terme de tension et lissage (§C.9) |
| `_compute_stats`, l. 57-62 et 88 | `city_life.gd:8` | `_housing` = Σ capacités des logements ; demande résidentielle (§C.10) |
| Bascule du logement social | `city_life.gd:150-156` | Inchangée (marque le bâtiment) ; les baux en cours passent au loyer social à la révision suivante |
| `_load` / `_save` | `game_scene.gd:832, 758` | Version 11 (§L) |

---

## H. Nouveaux fichiers

**Aucun.**
- Logements, baux, aides et précarité vont dans **`citizens.gd`** et **`households.gd`**.
- L'état des bâtiments va dans **`city_life.gd`** (architecture §7.5).

---

## I. Interactions avec les autres systèmes

| Système | Sens | Échange |
|---|---|---|
| Démographie (5.1) | ↔ | Arrivées et décohabitations demandent un logement ; naissances bornées par le surpeuplement (5.1 §C.8 : naissance refusée si le logement atteint son seuil de surpeuplement) ; décès → logement libéré |
| Économie (5.2) | ↔ | Loyer dans le budget ; impayés ; trajet → motif de déménagement ; locaux vacants (usure par vacance) |
| Services (5.4) | ↔ | Écoles dans le choix ; foyers, aides au logement (budget municipal) ; eau et électricité → qualité |
| Mobilité (5.5) | → | Domicile → trajets ; le déménagement recalcule les durées (`_cmin = −1`, existant) |
| Vie sociale (5.6) | ↔ | Précarité, rue → délinquance, cohésion ; attache au quartier |
| Environnement et santé (5.7) | ↔ | Nuisances → qualité ; insalubrité → maladie |
| Gouvernance (5.8) | ← | Logement social, condamnations, plafonds et aides comme leviers |
| Grand livre | → | Aides au logement ; loyers et entretien du logement social |

---

## J. Événements déclencheurs

| Cahier des charges | `kind` | `ids` | `vals` |
|---|---|---|---|
| ResidenceVacant | `logement_vacant` (bâtiment devenu entièrement vacant) | `bld` | logements |
| HouseholdMoved | `demenagement` (existant, `events.gd:29`) | `hid`, `from_bld`, `to_bld` | motif, quartiers |
| RentChanged | `loyer_modifie` (par bâtiment, à la révision) | `bld` | ancien et nouveau loyer moyen |
| HousingDegraded | `logement_degrade` (seuils 60, 40, 20) ; `abandon`, `condamnation`, `demolition` | `bld` | `hp`, cause |
| HouseholdAtRisk | `menage_en_difficulte` (entrée en « Impayé » ou « Procédure ») | `hid`, `bld` | arriérés, état |
| HomelessnessStarted | `sans_abri` | `hid` | personnes, cause (expulsion, séparation, fin d'hébergement) |
| — | `expulsion` (existant) | `hid`, `bld` | relogé, hébergé, rue |

---

## K. Conséquences immédiates et différées

| Déclencheur | Immédiat | Différé |
|---|---|---|
| Baisse de revenu (5.2) | Taux d'effort en hausse ; aide au logement recalculée | Difficulté → impayé → procédure → expulsion (au moins 4 mois de jeu) ; déménagement vers moins cher |
| Aide au logement accordée | Taux d'effort en baisse | Impayé évité (test d'acceptation) |
| Logement insalubre | Motif de départ ; risque sanitaire (5.7) | Vacance → usure → abandon → condamnation |
| Expulsion | Logement libéré ; ménage relogé, hébergé ou à la rue | Sans-abrisme visible (campements) ; demande de foyers ; détresse à la rue (5.1) |
| Déménagement entre quartiers | Populations des deux quartiers mises à jour le jour même | Demande de services du quartier d'arrivée (5.4) ; tension et valeur foncière |
| Vacance prolongée | Pas de loyer | Usure, puis abandon |

**Garde-fous** [PI] :
- révisions de loyer plafonnées ;
- valeur foncière lissée et bornée par la demande ;
- expulsions seulement après procédure ;
- aide plafonnée à 60 % du loyer.

---

## L. Sauvegardes et migrations

- **Version 11.**
  - **Bâtiment** : `occ`, `vacant_since`, `condemned_on` ; `hp` et `soot` existants ; **plus de `bad`**.
  - **Ménage** : `unit_type`, `lease_rent`, `lease_day`, `housing_state`, `state_since`, `arrears`.
- **Recalculé, non sauvegardé :** groupes de logements, `occ_w`, qualité, aides, tension.
- **Migration v10 → v11** :
  1. `bad` → `occ` : `bad ≥ 6` → condamné ; `bad ≥ 3` → abandonné (si vide, sinon occupé avec `hp ≤ 30`) ; sinon occupé ou vacant selon les occupants.
  2. `hp` absent (sauvegardes avant la révision 16) : `hp = 100 − 20 × bad`, borné à [10 ; 100].
  3. Ménages : `unit_type` = le plus petit type qui les contient sans surpeuplement, sinon le plus grand. `lease_rent` = loyer de marché au chargement. `housing_state` = Normal, ou Difficulté si l'effort dépasse 0,33.
  4. Groupes anonymes (5.1) : déjà convertis en ménages pondérés, puis logés selon (3).
  5. **Débordement** : si un bâtiment contient plus de ménages que de logements du bon type, le surplus est relogé ailleurs au premier jour ; sinon il passe à l'état « Hébergé ». Le rapport de migration l'indique.
- `_homeless` (sauvegardé aujourd'hui, `game_scene.gd:788`, rechargé l. 954) : converti en ménages d'une personne à l'état « Rue », sur la base d'un ménage pour `_homeless` arrondi.

---

## M. Interfaces et indicateurs

| Indicateur (cahier des charges §4) | Formule | Où |
|---|---|---|
| Taux de vacance (ville, quartier) | logements vacants ÷ logements, hors abandonnés et condamnés | Gestion, Logement ; vue thématique |
| Effort logement | médiane et part > 0,33 (existants : `median_effort`, `high_effort_share`) | Gestion (existant) |
| Surpeuplement | part des ménages au-delà du seuil de leur type | Gestion |
| Logements dégradés | part des logements avec `hp < 40` ; abandonnés ; condamnés | Gestion ; vue « état des bâtiments » |
| Ménages en difficulté | comptes par état (Difficulté, Impayé, Procédure) | Gestion |
| Sans-abrisme | personnes à l'état « Rue » et « Hébergé » ; places en foyer | Gestion (existant, modifié) |
| Prix et loyers par quartier | loyer médian des baux ; valeur foncière | Gestion ; vue « valeur foncière » (existante) |
| Aides au logement | nombre et montant (grand livre) | Gestion, Budget |
| Fiche d'un immeuble | logements par type (occupés / total), loyers, qualité, `hp`, statut, ménages en difficulté | Fiche (existante, enrichie) |

---

## N. Tests et critères d'acceptation

Ce sont des tests **proposés**, non exécutés dans cette phase. Le fichier prévu est `outils/tests/test_logement.gd` (nouveau, phase 8).

| ID | Test | Critère vérifiable |
|---|---|---|
| T-LOG-01 | **Une baisse de revenu peut dépasser le seuil d'effort** | Licenciement de l'unique actif : effort > 0,33 le jour même ; état « Difficulté » |
| T-LOG-02 | **Une aide peut éviter un impayé** | Même ménage avec un revenu par UC sous le plafond : aide > 0 ; aucun impayé sur 3 mois de jeu, alors que le témoin sans aide est en impayé |
| T-LOG-03 | **Un logement insalubre peut être quitté** | `hp` forcé à 35 : en moins d'1 an démographique (3 jours), au moins 80 % des ménages ayant un candidat ont déménagé |
| T-LOG-04 | **Le quartier d'arrivée actualise sa population et sa demande de services** | Après déménagement : population des quartiers d'origine et d'arrivée ± taille du ménage ; demande scolaire du quartier d'arrivée en hausse s'il y a des enfants |
| T-LOG-05 | Un ménage, un logement | Chaque jour : pour chaque (bâtiment, type), Σ poids ≤ `n` ; chaque ménage logé a exactement un logement |
| T-LOG-06 | Bail | Le loyer d'un ménage ne change qu'à la révision mensuelle, de 3 % au plus |
| T-LOG-07 | D2 | Aucune écriture de `bad` (contrôle statique) ; abandon seulement si vacant > 6 jours et `hp < 30` |
| T-LOG-08 | Parcours de précarité | Ménage sans revenu ni aide : Impayé → Procédure (3 mois) → Expulsé (1 mois) ; foyer libre → « Hébergé » ; aucun → « Rue » ; sans-abri = Σ personnes à l'état « Rue » |
| T-LOG-09 | Pas de hausse sans demande | Quartier sans ménage en recherche : valeur foncière non croissante sur 30 jours |
| T-LOG-10 | Logement social | Aucun ménage au-dessus du plafond de ressources ne signe un bail social |
| T-LOG-11 | Capacité préservée | Pour chaque génération : capacité totale en personnes = ancienne capacité ± 10 % |
| T-LOG-12 | Sauvegarde | Après rechargement : mêmes baux, états, statuts, `hp` |
| T-LOG-13 | Migration v10 → v11 | Emplacement 3 chargé ; aucun `bad` ; débordements signalés ; population inchangée |
| T-LOG-14 | Non-régression | test_phase2, test_etat, test_menages, test_run restent verts, ou sont mis à jour avec justification quand ils testent `bad` |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Pénurie de logements adaptés (types) | Arrivées bloquées, surpeuplement | Répartition par génération ; un ménage peut prendre jusqu'à deux types au-dessus ; demande résidentielle issue des ménages en recherche |
| Spirale de précarité (licenciements → expulsions) | Hausse brutale du sans-abrisme | Procédure de 4 mois au moins ; aides ; foyers ; hébergement par un tiers |
| Entretien conditionné à l'occupation | Quartiers qui se vident et s'effondrent | Usure de vacance lente ; rénovation possible ; leviers municipaux (5.8) |
| Changement d'équilibre des loyers | Effort médian différent de la révision 17 (cible actuelle : environ 20 %, `households.gd:33`) | Recalibrage de `RENT_BASE` avec le facteur de qualité ; test de non-régression de l'effort médian (± 3 points) |
| Logements interchangeables par type | Pas d'adresse d'appartement | Suffisant pour la simulation ; l'interface montre des comptes par type |

**Limite.** Aucun calcul n'a été exécuté dans cette phase. La part municipale des aides et les leviers de condamnation relèvent de 5.4 et 5.8.

---

## P. Points de décision

**Décidé le 10 décembre 2026 : recommandations retenues pour P5.3-D1 à P5.3-D4.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P5.3-D1** | Représentation des logements | A : groupes par (bâtiment, type), logements d'un même type interchangeables ; B : un enregistrement par appartement | **A** : même logique que les postes (P5.2-D1), aucun ajout lourd à la sauvegarde |
| **P5.3-D2** | Entretien des logements privés | A : entretien conditionné au taux d'occupation (≥ 50 %) ; B : entretien toujours assuré | **A** : donne un sens à la vacance et à l'abandon (D2) |
| **P5.3-D3** | Parcours de précarité | A : états complets (difficulté, impayé, procédure, expulsion, hébergement, rue) avec délais ; B : expulsion directe à l'impayé | **A** : demandé par le cahier des charges §4, et plus jouable (le joueur a le temps d'agir) |
| **P5.3-D4** | Accès au logement social | A : plafond de ressources par unité de consommation ; B : profils éligibles actuels | **A** : cohérent avec les revenus réels de 5.2 |
