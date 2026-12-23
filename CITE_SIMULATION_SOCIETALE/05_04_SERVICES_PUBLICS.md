# CITÉ — Phase 5.4 : Services publics et protection sociale

Rédigé le 10 décembre 2026. Base : révision 17, phases 1 à 4 et 5.1 à 5.3 validées. Décisions déjà prises qui s'appliquent ici :
- **P4** : horloge de simulation (`sim_clock.gd`), registre d'identifiants (`registry.gd`), point d'entrée unique de la trésorerie (`ledger.gd`), bus d'événements (`events.gd`).
- **P5.1-D1** : 1 an démographique = 3 jours de jeu.
- **P5.1-D2** : décès par incidents quand les secours arrivent en retard, plafonnés, réglage « Réduits » par défaut.
- **P5.2-D1, D2** : postes par (entreprise, niveau), 3 niveaux de qualification. Charges patronales hors budget municipal.
- **P5.3-D3, D4** : parcours de précarité complet ; logement social sous plafond de ressources ; aide au logement définie en 5.3.

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante (lignes vérifiées sur la révision 17).
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

**Temps.**
- **Jour** : couvertures, files d'attente, consultations, interventions, pannes.
- **Mois de jeu (30 jours)** : aides, budgets, effectifs.
- **Années démographiques (3 jours)** : scolarité (une année scolaire = 3 jours), santé de long terme.

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Catalogue | `SVC` (`city_data.gd:438`) : électricité 10, eau 11, clinique 12, école 13, commissariat 14, pompiers 15, parcs et monuments 16–20, dépôt de bus 21, foyer 22, soupe populaire 23, parking 24, décharge 25, incinérateur 26, épuration 27 | Complet pour un city builder ; pas d'effectifs ni d'horaires |
| Niveaux | `SVC_LV_RADIUS`, `SVC_LV_CAP`, `SVC_LV_UPKEEP` (`city_data.gd:496-498`) ; `_svc_lv` (`city_data.gd:1103`) | Un niveau 1 à 3 multiplie rayon, capacité, entretien |
| Budget par service | `_budget_f(kind)` (`city_data.gd:1086`) : budget en % / 100 | Agit sur rayon (√budget), capacité, entretien, unités de secours |
| Capacité | `SVC_CAPACITY := {12: 1500, 13: 450, 14: 3000, 15: 4000}` (`city_data.gd:542`) | Habitants servis (élèves pour l'école) |
| Couverture | `_fx_coverage` (`city_life.gd:927`), `_fx_stamp_buildings` (`city_life.gd:965`) : disque à vol d'oiseau, rayon `SVC.radius × SVC_LV_RADIUS × √budget` (`city_life.gd:975`) | Ignore le réseau : un quartier de l'autre côté d'une rivière sans pont est « couvert » (SER-07) |
| Saturation | `city_life.gd:977-983` : `served = _residents_near(...)` (× 0,21 pour l'école), `b.load = served / cap`, `eff = clamp(cap / served, 0,3, 1)` | La saturation réduit la couverture ; aucune file d'attente, aucun délai d'attente (SER-06) |
| Alertes | Liste `saturated` (`city_life.gd:1597`, ajout l. 1609, affichage l. 1632) | Correct |
| Éducation | `_assign` (`citizens.gd:816`) sur `_school_ids` (`citizens.gd:101`, rempli l. 733-754) | Affectation dans la limite des places ; pas de niveau scolaire, pas d'effet sur la qualification (SER-01) |
| Santé | `sick = clamp(0,3 − 0,35 × _cov[i] + 0,6 × pol + unsan)` (`city_life.gd:1291`) par bâtiment | Maladie par bâtiment, pas par personne ; pas de consultation (SER-02) |
| Secours | `dispatch.gd` : `UNITS := [0, 2, 3, 5]` par niveau (l. 30), choix de la station la plus proche **par le réseau** (`_station`, l. 300-315, via `routes.dist_or_estimate`), seuils `FIRE_SAVE` (l. 21), `MED_HOSP` (l. 24), résultats `_med_result` (l. 411) et `_grave` (l. 424) | Bon socle (SER-03 à SER-05) ; décès par incidents décidés en 5.1 (C.4 bis) |
| Entretien | `_monthly_flows` (`city_life.gd:103`) : `SVC.upkeep × SVC_LV_UPKEEP × budget × (0,35 + 0,65 × clamp(pop / 2500))` (l. 114) | Correct (SER-09) ; aucun salaire d'agent public |
| Aides | `PENSION 1350`, `AID_UNEMP 950`, `AID_CHILD 140`, `AID_MIN 600` (`households.gd:25-28`), ajoutées au revenu des ménages l. 193-206 | **Versées aux ménages mais jamais débitées nulle part** (SER-10, À CORRIGER) |
| Logement social | `social_subsidy` (`households.gd:59`, calculé l. 237) ajouté à l'entretien (`city_life.gd:139-140`) | Seule dépense sociale réellement payée |
| Subvention petite ville | `_subsidy = 900 × clamp(1 − pop / 1500)` (`city_life.gd:135`) | À garder (aide au démarrage) |
| Foyers, soupe | `_update_street` (`city_life.gd:552`) : `places = SHELTER_CAP × SVC_LV_CAP × budget` ; `_open_soup_kitchens` (l. 560), `_place_camps` (l. 622) | Agrégé (SER-11) ; repris par 5.3 (état « Hébergé ») |
| Réseaux | `_fx_networks` (`city_life.gd:1013`) : électricité `POWER_CAP 800` et eau `WATER_CAP 600` (`city_data.gd:544, 546`) par composante routière | Pas de panne (SER-12) |

**Constat d'échelle (calculé sur le code, pas exécuté).** L'impôt résidentiel vaut `personnes × 1,1 × (0,6 + foncier) × taux` (`city_life.gd:123-124`), soit 0,66 à 1,76 € par habitant et par mois au taux par défaut de 9 % (`_tax`, `city_data.gd:828`, donc `taux` = 9 / 9 = 1). Une aide chômage vaut 950 € par mois. 240 chômeurs coûteraient 228 000 € par mois. Une ville de 5 000 habitants lève donc de 3 300 à 8 800 € d'impôt résidentiel par mois. **La trésorerie municipale ne peut donc pas payer les aides nationales à l'échelle réelle.** Ce point fonde la recommandation de P5.4-D1.

---

## B. Objectifs fonctionnels

1. **Institutions** : chaque bâtiment de service devient une institution avec une capacité, un effectif, une qualité, des horaires et des files d'attente.
2. **Accès par le réseau** : la couverture suit les routes, plus le vol d'oiseau (SER-07).
3. **Éducation** : affectation par âge, places et distance ; l'éducation reçue fixe la qualification (lien 5.2).
4. **Santé** : besoins individuels abstraits (âge, environnement, précarité), consultations, hospitalisations, malaises ; lien avec la mortalité (5.1).
5. **Secours** : saturation, délais d'intervention, deux nouveaux types d'incidents issus de 5.1.
6. **Protection sociale** : programmes d'aide avec éligibilité, montant, durée et financeur ; chaque euro versé a une origine (corrige SER-10).
7. **Services essentiels** : saturation et pannes de l'électricité, de l'eau, de l'assainissement et des déchets (SER-12).
8. **Investissement** : une capacité nouvelle n'est effective qu'après construction **puis** recrutement (test d'acceptation du cahier §5).
9. **Indicateurs** du cahier §5 : couvertures scolaire et médicale, occupation, délais d'attente et d'intervention, dépenses sociales, éligibles non couverts, qualité par quartier.

---

## C. Règles de simulation

### C.1 Institutions

Une institution (nouveau) est créée pour chaque bâtiment de service des types 12 à 15, 21, 22 (et 23 si P5.4-D2 retient des bénévoles). Les réseaux (10, 11, 25–27) restent gérés par composante (C.7).

**Capacité effective**

```
cap_eff = cap_base × SVC_LV_CAP[niveau] × budget × taux_effectif × (0,5 + 0,5 × état)
```

- `cap_base` = `SVC_CAPACITY[kind]` (inchangé) ; foyer : `SHELTER_CAP`.
- `taux_effectif` = agents en poste ÷ agents requis, borné à [0, 1].
- `état` = `hp / 100` du bâtiment (D2).

**Effectifs requis** [PI] (pour un niveau 1 à budget 100 %) :

| Institution | Agents requis | Niveau de qualification (5.2) |
|---|---|---|
| École (450 élèves) | 18 enseignants + 4 agents | 2 (enseignants), 0 (agents) |
| Clinique (1 500 habitants) | 3 médecins + 6 soignants + 2 agents | 2, 1, 0 |
| Commissariat | 2 agents par véhicule (`UNITS`) + 2 | 1 |
| Caserne | 3 agents par véhicule + 2 | 1 |
| Dépôt de bus | 1 conducteur par bus + 2 | 1 |
| Foyer (150 places) | 5 agents | 1 |

Les agents requis sont multipliés par `SVC_LV_CAP[niveau] × budget`. Justification : un enseignant pour 25 élèves environ (ordre de grandeur français) ; les autres valeurs sont des paramètres initiaux.

**Effectifs** [DÉC P5.4-D2]. Recommandation : les postes d'institution sont des **postes publics** dans les pools de 5.2, avec l'employeur « Ville » (fid réservé 0). Les recrutements passent par la même passe (priorité 25 de l'horloge). Le salaire est payé par le ledger, à l'échelle de jeu (C.6). L'entretien `SVC.upkeep` est divisé en deux parts pour garder le coût total d'une ville existante : 40 % fonctionnement, 60 % masse salariale [PI].

**Qualité** (0 à 1) : `q = 0,4 × taux_effectif + 0,3 × état + 0,3 × (1 − saturation)`, avec `saturation = clamp(demande / cap_eff − 1, 0, 1)`.

**Horaires** [PI] : école 8 h–17 h (jours ouvrés), clinique 8 h–20 h, secours et foyer 24 h/24. Ils servent la mobilité (5.5) ; hors horaires, une demande de soins non urgente attend le lendemain.

### C.2 Accès par le réseau [DÉC P5.4-D3]

Recommandation : une **distance par le réseau routier** remplace le disque pour les services à rayon (12–21).

- Une **recherche en largeur multi-sources** (nouveau, dans `routes.gd`) part des cellules de route des institutions d'un même type. Elle donne, pour chaque cellule de route, la distance réseau `d` et l'institution la plus proche.
- Chaque cellule (bâtiment) prend la valeur de sa route de façade : `couverture = f × eff × clamp(1 − d / rayon_réseau, 0, 1)`.
- `rayon_réseau = 1,3 × rayon actuel` [PI] (un trajet par la route est plus long que la ligne droite).
- Recalcul : à chaque changement du réseau (`routes.rebuild`, `routes.gd:46`), à la construction ou la démolition d'un service, et une fois par jour. Coût estimé : 64 × 64 = 4 096 cellules par type de service, soit 9 types, environ 37 000 visites, ce qui est bien inférieur à une passe `_fx_coverage` actuelle.
- Les parcs et monuments (16–20) gardent le disque (on y accède aussi à pied, hors route).
- La saturation n'est plus estimée par `_residents_near` : chaque bâtiment connaît son institution affectée, la demande est comptée exactement.

### C.3 Éducation

**Tranches** (statuts de 5.1) :
- **Crèche** (0–2 ans) : service facultatif ; places dans les écoles de niveau 2 ou plus [PI 10 % des places]. Une place libère un parent pour l'emploi (5.2 : le second adulte d'un ménage avec un enfant de 0–2 ans sans place reste inactif à 50 % [PI]).
- **École** (3–17 ans, statut « élève ») : obligatoire.

**Affectation** (chaque début d'année scolaire, soit tous les 3 jours, et à chaque arrivée) :
1. Un élève va à l'école la plus proche par le réseau qui a de la place, si `d ≤ rayon_réseau`.
2. Sinon, liste d'attente de l'école la plus proche. L'élève est « éligible non couvert ».
3. Une place libérée est donnée au plus ancien en attente.

**Acquis** : chaque année scolaire suivie ajoute `q` (qualité de l'école) à `edu` de la personne. Une année sans place ajoute 0.

**Qualification à 18 ans** (5.2, P5.2-D2) [PI] :
- `edu_moyen = edu ÷ 15` (15 années de 3 à 17 ans).
- Niveau 0 si `edu_moyen < 0,5` ; niveau 1 si `< 0,8` ; sinon niveau 2 avec une probabilité de 0,5, sinon niveau 1. Le passage par le statut « étudiant » (5.1) donne le niveau 2.

Le lien SER-01 → ECO devient causal : une ville sans écoles produit une main-d'œuvre peu qualifiée 15 ans démographiques (45 jours de jeu) plus tard.

### C.4 Santé [DÉC P5.4-D4]

Recommandation : une **santé abstraite individuelle**.

- Chaque personne a un indice `santé` ∈ [0, 1] (octet dans la table des personnes de 5.1), initialisé à `1 − 0,005 × âge` [PI].
- **Besoin de soins** (tirage par personne et par jour, en calcul vectorisé sur la table) :
  ```
  p = base(âge) × (1 + 1,5 × pollution + 1,0 × insalubrité + 0,8 × précarité)
  base : 0,002 (0–17), 0,003 (18–64), 0,008 (65+) [PI]
  ```
  `pollution` et `insalubrité` reprennent les termes de `city_life.gd:1291` ; `précarité` vaut 1 dans les états Impayé, Procédure, Expulsé et Rue (5.3).
- **Consultation** : la personne entre dans la file de sa clinique. Débit : `cap_eff ÷ 30` consultations par jour [PI].
  - Soignée le jour même ou en attente ≤ 2 jours : `santé += 0,05`.
  - Attente > 5 jours [PI] ou pas de clinique accessible : `santé −= 0,1`, et une probabilité de **malaise** de 0,05 par jour d'attente [PI] (incident T_MED de `dispatch`).
- **Hospitalisation** : issue d'un malaise traité dans le délai `MED_HOSP` (`dispatch.gd:24`) ; la personne est hors activité 1 à 3 jours [PI].
- **Mortalité** : le risque de Gompertz de 5.1 est multiplié par `1 + 1,5 × (1 − santé)` [PI]. Le cas grave d'un malaise trop tardif suit les décès par incidents de 5.1 (C.4 bis), avec leurs plafonds.
- **Prévention** : la couverture santé du quartier réduit `p` de 30 % au plus (reprend l'idée du terme `−0,35 × _cov[i]`).
- **Compatibilité** : `b.sick` reste calculé (moyenne de `1 − santé` des habitants) pour l'affichage et les tests existants.

### C.5 Secours

- **Inchangé** : choix de la station par le réseau (`dispatch.gd:300-315`), seuils et unités.
- **File d'attente** : un incident sans unité libre attend (`_send_pending`, `dispatch.gd:317`) ; le délai d'attente est mesuré à part du trajet. Indicateur « délai d'intervention » = attente + trajet.
- **Effectifs** : `units_of(b)` (`dispatch.gd:277`) est plafonné par `agents en poste ÷ agents par véhicule`.
- **Nouveaux types** (issus de 5.1, C.4 bis) :
  - **Agression** (T_ASSAULT) : police et ambulance ; probabilité liée à la criminalité du quartier (`_q_crime`).
  - **Détresse à la rue** (T_STREET) : ambulance ou maraude du foyer ; probabilité liée au nombre de personnes à la rue (5.3) et au froid (`weather`).
- **Décès** : seulement par la table de 5.1 (C.4 bis), avec la grâce sous 500 habitants et les 30 premiers jours.

### C.6 Protection sociale [DÉC P5.4-D1]

**Programme d'aide** (nouveau, `aid_programs.gd`) : `{id, nom, éligibilité, montant, durée, financeur, part_municipale, plafond_budget}`.

| Programme | Éligibilité | Montant [PI] | Durée | Financeur (recommandé) |
|---|---|---|---|---|
| PENSION | Retraité (5.1) | 1 350 € par retraité (`households.gd:25`) | à vie | National |
| AID_UNEMP | Chômeur indemnisé | 950 € (`households.gd:26`) | 24 mois de jeu, puis AID_MIN | National |
| AID_CHILD | Ménage sous 1 400 €/UC avec enfants | 140 € par enfant (`households.gd:27`) | tant qu'éligible | National |
| AID_MIN | Revenu du ménage < 600 € (`households.gd:28`) | complément jusqu'à 600 € | tant qu'éligible | National |
| AIDE_LOGEMENT | 5.3 : `clamp(loyer − 0,25 × revenu, 0, 0,6 × loyer)`, sous 1 400 €/UC | idem | tant qu'éligible | National |
| SOCIAL_LOG | Différence de loyer du logement social (`households.gd:237`) | inchangé | bail | **Municipal** (déjà payé, `city_life.gd:139-140`) |
| AIDE_URGENCE (nouveau) | État Difficulté ou Impayé (5.3) | jusqu'à 1 mois de loyer, échelle de jeu | une fois par an démographique | **Municipal** |
| FOYERS, MARAUDES | Personnes Expulsées ou à la Rue | places | — | **Municipal** (entretien du foyer) |

**Règle de financement recommandée (option A)** :
- Les programmes nationaux sont versés aux ménages en euros réels, **hors trésorerie municipale**, comme les charges patronales de 5.2. Ils figurent dans les comptes de la ville sous « transferts nationaux reçus par les habitants » (indicateur, pas une dépense).
- Les programmes municipaux sont débités par `ledger.gd`, catégorie `social`, à l'échelle de jeu : `coût_jeu = montant_réel × ECHELLE_SOCIALE` avec `ECHELLE_SOCIALE = 0,002` [PI] (rapport entre l'impôt par habitant du jeu, environ 1,5 €, et un ordre de grandeur réel de quelques centaines d'euros).
- **Le joueur décide** : budget du programme AIDE_URGENCE en % (comme `_budget`), et plafond mensuel. Les éligibles au-delà du plafond sont « éligibles non couverts ».

Ainsi SER-10 est corrigé : chaque aide a un financeur nommé, et chaque euro municipal passe par le ledger.

### C.7 Services essentiels

**Saturation** (existant, `_fx_networks`, `city_life.gd:1013`) : demande > capacité d'une composante, donc des bâtiments sans électricité ou sans eau. Ajout : les bâtiments servis sont choisis par priorité (services publics, puis logements, puis entreprises), plus par ordre de parcours.

**Pannes** [DÉC P5.4-D5] (nouveau) :
- Probabilité par jour et par installation (10, 11, 26, 27) : `0,002 × (1 + 3 × (1 − état)) × (1 + 2 × (1 − budget))` [PI].
- Durée : 0,5 à 2 jours [PI] ; la composante perd la capacité de l'installation.
- Une installation dont `hp < 30` tombe en panne deux fois plus souvent ; l'entretien (budget) la répare.
- Réglage de difficulté « Pannes : Désactivées / Réduites / Normales », « Réduites » par défaut (même logique que P5.1-D2).
- Effets : une entreprise sans électricité ne produit pas ce jour-là (5.2) ; un logement sans eau compte comme insalubre pour la santé (C.4) et la satisfaction (5.6).

### C.8 Investissement et délai

Construire ou monter de niveau une institution :
1. **Chantier** : `b.build` (existant) ; capacité nulle pendant le chantier.
2. **Recrutement** : à la fin du chantier, les agents requis augmentent ; les postes sont ouverts dans les pools (5.2) ; le taux d'effectif monte au rythme des embauches (au plus 20 % des postes par jour [PI]).
3. La capacité effective suit `taux_effectif` (C.1).

Baisser le budget réduit tout de suite les agents requis ; les agents en trop partent en 10 jours [PI] (licenciement public, publié comme en 5.2).

### C.9 Qualité par quartier

Pour chacun des 64 quartiers (`Q_SIZE = 8`), chaque jour : couverture scolaire, couverture médicale, attente moyenne à la clinique, délai d'intervention moyen par type, part des éligibles non couverts. Ces valeurs alimentent la valeur foncière (5.3), la satisfaction (5.6) et l'attractivité (5.1).

---

## D. Données nécessaires

| Donnée | Valeur | Source |
|---|---|---|
| `SVC`, `SVC_CAPACITY`, `SVC_LV_*` | existants | `city_data.gd:438, 542, 496-498` |
| Agents requis par institution | C.1 | [PI] ; enseignants : environ 1 pour 25 élèves |
| Part salariale de l'entretien | 0,6 | [PI] |
| Rayon réseau | 1,3 × rayon actuel | [PI] |
| Tranches scolaires | 0–2, 3–17 | 5.1 |
| Seuils de qualification | 0,5 et 0,8 | [PI] |
| Taux de besoin de soins | 0,002 / 0,003 / 0,008 par jour | [PI] |
| Attente critique | 5 jours | [PI] |
| Montants d'aides | `households.gd:25-28`, 5.3 | existants |
| `ECHELLE_SOCIALE` | 0,002 | [PI], calcul §A |
| Pannes | 0,002 par jour, 0,5–2 jours | [PI] |

Aucun chiffre externe n'est utilisé ici ; aucune source nouvelle n'est citée.

---

## E. Structures et identifiants

| Structure | Clé | Champs | Sauvegardé |
|---|---|---|---|
| Institution (nouveau) | `iid` = identifiant stable du bâtiment (`registry.gd`) | `kind`, `staff_need[3]`, `staff[3]`, `queue` (pids), `quality`, `demand`, `served` | oui |
| Affectation | personne | `school_iid`, `clinic_iid` (dérivé de la carte de couverture, non sauvegardé), `edu` (uint8, × 10), `sante` (uint8) | `edu`, `sante`, `school_iid` oui |
| Carte d'accès (nouveau) | (type, cellule de route) | `dist`, `iid` le plus proche | non (recalculée) |
| Programme d'aide (nouveau) | `aid_id` (chaîne) | C.6 ; `budget`, `plafond`, `paid_month`, `uncovered` | paramètres et compteurs oui |
| Droit ouvert | (ménage, aid_id) | `since`, `months_left` | oui |
| Panne (nouveau) | `bid` installation | `until` (jour) | oui |
| Incident | existant (`dispatch.gd:140`) | + `wait` (attente), types T_ASSAULT, T_STREET | oui |

---

## F. Algorithmes et calculs

**Ordre dans l'horloge (P4)** :
- 20 économie : salaires publics débités (ledger).
- 25 recrutement : postes publics pourvus.
- 30 ménages : aides calculées et versées (mois) ; aide d'urgence.
- 40 démographie : santé de long terme, mortalité pondérée.
- 45 (nouveau) services : cartes d'accès si invalides, affectations, files de clinique, pannes.
- 50 secours : incidents, dont malaises issus des files.
- 70 indicateurs : quartiers.

**Recherche multi-sources** (pseudo-code) :
```
pour chaque type t :
    file ← routes des institutions de type t (dist 0, iid)
    tant que file non vide : propager aux routes voisines si dist + 1 < dist connue
```

**Files de clinique** : par institution, débit quotidien `cap_eff ÷ 30` ; on sert d'abord les plus âgés puis les plus anciens dans la file [PI].

**Aides (mois)** : pour chaque ménage, éligibilité de chaque programme dans un ordre fixe (PENSION, AID_UNEMP, AID_CHILD, AIDE_LOGEMENT, AID_MIN en dernier car c'est un complément). Programmes municipaux : servis jusqu'au plafond, les autres comptés comme non couverts.

---

## G. Fonctions existantes à modifier

| Fonction | Lieu | Changement |
|---|---|---|
| `_fx_coverage` | `city_life.gd:927` | Services 12–15 et 21 : lit la carte d'accès (C.2) au lieu de `_stamp` ; parcs inchangés |
| `_fx_stamp_buildings` | `city_life.gd:965` (saturation l. 977-983) | Saturation par demande exacte de l'institution ; `cap` × taux d'effectif × état |
| `_residents_near` | `city_life.gd:1341` | Plus utilisée pour la saturation ; conservée pour d'autres appels |
| Formule `sick` | `city_life.gd:1291` | Devient la moyenne de `1 − santé` des habitants (C.4) |
| `_monthly_flows` | `city_life.gd:103` (entretien l. 114, social l. 139-140) | Entretien = fonctionnement + salaires publics ; dépenses municipales sociales via le ledger |
| `households.compute` | `households.gd:183` (aides l. 193-206) | Aides par programmes (C.6) ; montants inchangés |
| `_assign` | `citizens.gd:816` | Affectation scolaire par distance réseau et liste d'attente |
| `_station`, `units_of` | `dispatch.gd:300, 277` | Unités plafonnées par les effectifs |
| `_generate`, `_send_pending` | `dispatch.gd:175, 317` | Nouveaux types ; mesure de l'attente |
| `_med_result`, `_grave` | `dispatch.gd:411, 424` | Hospitalisation d'une personne ; décès selon 5.1 |
| `_update_street` | `city_life.gd:552` | Places du foyer × taux d'effectif |
| `_fx_networks` | `city_life.gd:1013` | Pannes et priorité de desserte |
| Fiche de bâtiment | `game_ui.gd:1137` | Effectif, qualité, file, attente |
| Gestion, services sociaux | `gestion.gd:861, 1058` | Places effectives, dépenses sociales, non couverts |

---

## H. Nouveaux fichiers

| Fichier | Rôle | Écrit |
|---|---|---|
| `institutions.gd` | Institutions, effectifs, qualité, files, affectations, pannes, indicateurs par quartier | institutions, affectations |
| `aid_programs.gd` | Programmes, éligibilité, versements, compteurs | droits ouverts ; débits municipaux via `ledger.gd` |
| Fonction `multi_source_dist` dans `routes.gd` (pas un fichier) | Carte d'accès | carte d'accès |

Un seul écrivain par donnée (P4) : `institutions.gd` écrit les capacités, `aid_programs.gd` les droits, `ledger.gd` la trésorerie.

---

## I. Interactions avec les autres systèmes

| Dimension | Sens | Contenu |
|---|---|---|
| Démographie (5.1) | ← | Âges et statuts : crèche, élèves, retraités |
| Démographie (5.1) | → | Santé → mortalité ; décès par incidents (plafonnés) |
| Économie (5.2) | ↔ | Postes publics dans les pools ; qualification issue de l'éducation ; pannes → production ; crèche → activité des parents |
| Logement (5.3) | ↔ | Aide au logement, logement social, foyers ; précarité → besoin de soins ; couverture → valeur foncière |
| Mobilité (5.5) | → | Trajets école et soins (MOB-05), horaires des institutions ; accès par le réseau |
| Vie sociale (5.6) | → | Qualité des services, attentes et délais → satisfaction ; agressions |
| Environnement (5.7) | ← | Pollution, insalubrité → santé ; eau et assainissement |
| Gouvernance (5.8) | ↔ | Budgets par service et par programme ; créations d'institutions ; arbitrages |

---

## J. Événements déclencheurs

Format P4 : `kind/day/src/ids/vals/cause/text`.

| Événement (cahier §5) | Émis par | Quand |
|---|---|---|
| `InstitutionCapacityChanged` | institutions | Fin de chantier, changement de niveau, de budget ou d'effectif de plus de 10 % |
| `ServiceDemandCreated` | institutions | Entrée en file (agrégé par jour et par institution) |
| `ServiceOverloaded` | institutions | `saturation > 0` trois jours de suite ; levé à la fin |
| `AidGranted` | aid_programs | Ouverture d'un droit (agrégé par mois et par programme) ; `AidEnded` à la fin |
| `IncidentReported` | dispatch | Création d'un incident |
| `EmergencyResponseCompleted` | dispatch | Résultat (à temps, hospitalisé, grave, décès) |
| `OutageStarted`, `OutageEnded` (nouveaux) | institutions | Panne d'une installation |

---

## K. Conséquences immédiates et différées

| Cause | Immédiat | Différé |
|---|---|---|
| Arrivée de population | Demande et files en hausse | Saturation, attentes, baisse de qualité, départs (5.1) |
| Nouvelle école | Chantier | Places après recrutement ; qualification meilleure 15 ans démographiques plus tard |
| Clinique saturée | Attentes | Malaises, hospitalisations, mortalité un peu plus forte |
| Budget du commissariat réduit | Moins d'agents requis | Délais plus longs, criminalité, agressions |
| Plafond d'aide d'urgence atteint | Éligibles non couverts | Impayés, procédures, rue (5.3) |
| Panne d'électricité | Entreprises arrêtées, insatisfaction | Pertes de revenu, fermetures possibles (5.2) |

---

## L. Sauvegardes et migrations

- **v11** (P4) ajoute : institutions (`staff`, `queue`, `quality`), personnes (`edu`, `sante`, `school_iid`), programmes (paramètres, compteurs), droits ouverts, pannes, `wait` des incidents.
- **Migration v10 → v11** :
  - Institutions créées depuis les bâtiments existants avec un **effectif complet** (`taux_effectif = 1`) pour éviter une chute de capacité au chargement. Les postes publics sont marqués pourvus par des chômeurs ou des inactifs qualifiés tirés au hasard ; s'il en manque, le taux est plafonné et un événement le signale.
  - `sante = 1 − 0,005 × âge − 0,3 × b.sick` du logement.
  - `edu` estimé depuis la qualification de 5.2 (niveau 0 : 6, niveau 1 : 10, niveau 2 : 13).
  - Droits ouverts reconstruits par éligibilité au premier mois.
- Test de chargement de l'emplacement 3 (comme `test_compat`) et de toutes les sauvegardes v10 de la révision 17.

---

## M. Interfaces et indicateurs

- **Fiche d'institution** : places ou capacité, demande, file, attente moyenne, effectif (requis / en poste par niveau), qualité, état.
- **Onglet Services** (Gestion) : couvertures scolaire et médicale (ville et quartiers), taux d'occupation, délais d'attente, délais d'intervention par type, pannes en cours.
- **Onglet Social** : dépenses sociales municipales (par programme), transferts nationaux reçus, éligibles non couverts, budget et plafond d'aide d'urgence.
- **Couches de carte** : accès par le réseau (distance), qualité par quartier, files de clinique.
- **Alertes** : saturation (existant, `city_life.gd:1597`), panne, liste d'attente scolaire.

---

## N. Tests et critères d'acceptation

**Tests proposés, aucun exécuté dans cette phase.**

| ID | Objet | Critère |
|---|---|---|
| T-SER-01 | Cahier §5 : arrivée de population | +20 % d'habitants → demande de la clinique +20 % ± 5 % |
| T-SER-02 | Cahier §5 : capacité insuffisante | Demande > capacité → attente moyenne croissante sur 10 jours |
| T-SER-03 | Cahier §5 : investissement avec délai | Nouvelle école : capacité nulle pendant le chantier, puis montée avec les embauches, pleine en ≤ 10 jours si chômeurs qualifiés |
| T-SER-04 | Cahier §5 : aide → budget du ménage | Ouverture d'AID_UNEMP → revenu du ménage +950 € le mois suivant |
| T-SER-05 | SER-10 corrigé | Somme des débits municipaux sociaux = somme des versements municipaux (ledger) ; aucun programme sans financeur |
| T-SER-06 | Accès par le réseau | Quartier séparé par une rivière sans pont : couverture 0 ; après un pont : > 0 |
| T-SER-07 | Coût de la carte d'accès | Recalcul < 2 ms sur la carte de test (mesure sur la machine de test, à refaire sur le PC du propriétaire) |
| T-SER-08 | Éducation → qualification | Ville sans école pendant 45 jours : part des 18 ans au niveau 0 > 80 % |
| T-SER-09 | Liste d'attente | Places libérées → données au plus ancien en attente |
| T-SER-10 | Santé | Pollution forte → `santé` moyenne en baisse et consultations en hausse |
| T-SER-11 | Malaise sur attente | Clinique supprimée → malaises en hausse, décès bornés par le plafond de 5.1 |
| T-SER-12 | Effectifs et secours | Commissariat à 50 % d'effectif → unités disponibles divisées par 2 |
| T-SER-13 | Nouveaux incidents | Personnes à la rue > 0 par grand froid → incidents T_STREET générés |
| T-SER-14 | Pannes | Réglage « Désactivées » : aucune panne en 60 jours ; « Normales » : au moins une sur une installation à `hp < 30` |
| T-SER-15 | Plafond d'aide municipale | Plafond atteint → éligibles non couverts > 0 ; dépense ≤ plafond |
| T-SER-16 | Migration v10 → v11 | Emplacement 3 chargé ; capacités des services identiques à ± 1 % au premier jour |
| T-SER-17 | Non-régression | `test_phase45` (secours) et `test_phase3` (écoles) passent |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Postes publics vacants (pas de qualifiés) | Services faibles, spirale éducative | Recrutement au niveau inférieur avec une qualité réduite [PI] ; migration avec effectif complet |
| Échelle des aides | Trésorerie municipale écrasée si les aides nationales y sont débitées | P5.4-D1 option A ; `ECHELLE_SOCIALE` |
| Santé individuelle coûteuse | Calcul par personne chaque jour | Calcul vectorisé sur la table ; tirage groupé par (quartier, tranche d'âge) si besoin (7.2) |
| Pannes frustrantes | Perte de contrôle | Réglage « Réduites » par défaut ; alertes ; lien avec l'entretien |
| Couverture par le réseau | Valeurs foncières changées sur les anciennes villes | Rayon × 1,3 ; test de non-régression de la valeur foncière moyenne (± 5 %) |
| Liste d'attente scolaire | Familles bloquées | Indicateur « éligibles non couverts » et alerte |

**Limites.** Aucun calcul n'a été exécuté dans cette phase. Les paramètres [PI] seront calibrés en phase 7 et 8. Les trajets vers l'école et la clinique relèvent de 5.5 ; la satisfaction liée aux services, de 5.6 ; les arbitrages budgétaires, de 5.8.

---

## P. Points de décision

**Décidé le 10 décembre 2026 : recommandations retenues pour P5.4-D1 à P5.4-D5.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P5.4-D1** | Financement des aides | A : aides nationales hors trésorerie (comme les charges patronales), programmes municipaux payés par le ledger à l'échelle de jeu ; B : la ville paie une part des aides nationales ; C : la ville paie tout | **A** : l'échelle de l'impôt (environ 1,5 € par habitant et par mois) ne permet ni B ni C sans tout recalibrer ; A corrige SER-10 en nommant chaque financeur |
| **P5.4-D2** | Effectifs des institutions | A : postes publics réels dans les pools de 5.2 (employeur « Ville »), salaires via le ledger ; B : taux d'effectif abstrait tiré du budget | **A** : donne le délai de recrutement demandé par le cahier et relie services et emploi |
| **P5.4-D3** | Accessibilité | A : distance par le réseau routier (recherche multi-sources) ; B : disque actuel | **A** : corrige SER-07 ; coût faible ; parcs et monuments gardent le disque |
| **P5.4-D4** | Santé | A : indice de santé individuel, files de consultation ; B : maladie par bâtiment (actuel) | **A** : demandé par le cahier §5 ; `b.sick` reste dérivé pour l'affichage |
| **P5.4-D5** | Pannes des réseaux | A : pannes liées à l'état et au budget, réglage « Réduites » par défaut ; B : aucune panne | **A** : demandé par le cahier §5, jouable grâce au réglage |
