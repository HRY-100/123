# CITÉ — Phase 5.6 : Vie sociale et comportements

Rédigé le 10 décembre 2026. Base : révision 17, phases 1 à 4 et 5.1 à 5.5 validées. Décisions déjà prises qui s'appliquent ici :
- **P4** : horloge, registre, bus d'événements ; un seul écrivain par donnée.
- **P5.1** : table des personnes ; agents visibles ≤ 10 000, ménages pondérés au-delà.
- **P5.2** : budget du ménage (poste « loisirs », reste à vivre, impayés).
- **P5.3** : qualité du logement, précarité.
- **P5.4** : qualité des services par quartier, attentes, délais.
- **P5.5** : coût généralisé des trajets, accessibilité par profil, mobilité réduite.
- **Réglage du moral du 4 décembre 2026** (options A + B : exigence progressive jusqu'à `EXPECT_POP` et plateau de couverture) : toute refonte doit garder ce comportement.

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante (lignes vérifiées sur la révision 17).
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

**Temps.**
- **Heure simulée** : activités, co-présence.
- **Jour** : satisfaction, relations, plaintes.
- **Année démographique (3 jours)** : évolution des préférences et de l'attachement au quartier.

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Satisfaction | `_fx_sat` (`city_life.gd:1273`) : par bâtiment, `sat = 0,64 + _mood − 0,2 × exigence + _cov_bonus − 0,4 × pollution − 0,15 × bruit − 0,3 × criminalité − 0,2 × maladie` (l. 1300), puis − trajets, − chômage du quartier, − campements (l. 1301-1304) ; pénalités électricité, eau, déchets, incendie ; `b.sat` (l. 1324) | **Score unique** : les causes sont mélangées (SOC-06, À REFACTORER) |
| Bonus de couverture | `_cov_bonus` (`city_life.gd:1335`) : santé 0,12, école 0,12, police 0,08, pompiers 0,08, parcs 0,15, bus 0,1, avec plateau `_cov_sat` (l. 1330) | Réglage A + B du 4 décembre |
| Exigence | `EXPECT_POP 25000` (`city_data.gd:70`) | Réglage A + B |
| Moyenne | `_avg_sat` (`city_life.gd:65`) ; utilisée par la demande résidentielle (l. 88), l'attractivité (l. 340), les départs (l. 344), le HUD (`game_scene.gd:1336`), Gestion (`gestion.gd:236, 828, 1063`), le tableau de bord (`game_ui.gd:747`) | Pivot de plusieurs boucles : à préserver |
| Humeur | `_mood` (`city_data.gd:630`), −25 % par mois (`city_life.gd:232`) ; écrite par `missions.gd:656, 662, 775`, bornée à ± 0,15 | Humeur politique générale (GOV-07), plusieurs écrivains (cartographie, phase 3) |
| Loisirs | Sorties 9 h 30–20 h 30 (`citizens.gd:673-683`) ; `_pick_fun` (`citizens.gd:860`) : 35 % lieu de loisir, sinon commerce, le plus proche de 6 tirés au sort ; `_leis_ids` (l. 757) : parcs, places, grand parc, horloge, stade (`SVC` 16–20) | Aucune préférence, aucune capacité des lieux (SOC-01) |
| Culture | — | Absente (SOC-02) |
| Relations | Appartenance au ménage seulement | Pas d'amis, voisins, collègues (SOC-03, SOC-04) |
| Associations | Soupe populaire « association » (`SVC` 23) | Pas de participation (SOC-05) |
| Isolement, tensions, plaintes, événements collectifs | — | Absents (SOC-07 à SOC-09) |
| Préférences | — | Absentes (SOC-10) |
| Criminalité | `_crime` par case (`city_life.gd:1242-1254`) | Sert à la dimension « sécurité » |

---

## B. Objectifs fonctionnels

1. **Préférences légères** bornées : prix, transport, sociabilité, loisirs, bruit, attachement au quartier. Elles orientent des choix sans être des étiquettes.
2. **Relations** familiales, amicales, professionnelles et de voisinage, avec type, intensité, état et évolution ; nombre de liens actifs plafonné.
3. **Activités** choisies selon l'horaire, le budget, la distance, les préférences et la capacité des équipements ; elles produisent trajets et fréquentation.
4. **Risque d'isolement** et **cohésion** : indicateurs simulés, pas des diagnostics.
5. **Satisfaction en sept dimensions séparées** : sécurité, logement, emploi, environnement, services, relations, finances. Plus le **stress**.
6. **Tensions locales** : plaintes avec cause, durée et conditions de résolution.
7. **Événements collectifs** : fêtes, matchs, marchés.
8. **Ne pas casser** les boucles qui lisent `_avg_sat` ni le réglage du moral du 4 décembre.

---

## C. Règles de simulation

### C.1 Préférences légères

Chaque personne de 11 ans et plus reçoit six valeurs dans [0, 1] (nouveau, octets dans la table des personnes) :

| Préférence | Effet |
|---|---|
| Prix | Poids du coût dans la recherche de logement (5.3) et le choix modal (5.5) |
| Transport | Tolérance au temps de trajet (5.5) ; poids du trajet dans la satisfaction |
| Sociabilité | Probabilité de sortir, de créer des liens, d'adhérer à une association |
| Loisirs | Fréquence des sorties ; poids des équipements dans la satisfaction |
| Bruit | Sensibilité au bruit (satisfaction environnement, plaintes) |
| Attachement | Frein au déménagement et au départ de la ville (5.1, 5.3) |

- Tirage : moyenne de deux tirages uniformes (forme en cloche centrée sur 0,5) [PI] ; un léger décalage selon l'âge (attachement + 0,1 au-delà de 60 ans, sociabilité + 0,1 entre 15 et 30 ans) [PI].
- Les enfants héritent de la moyenne de leurs parents ± 0,2 à 11 ans.
- L'attachement monte de 0,02 par année démographique passée dans le même quartier, plafonné à 1 [PI].
- Effet borné : une préférence modifie un poids de ± 30 % au plus [PI]. Personne n'est « le bruyant » ou « le casanier » : ce sont des tendances.

### C.2 Relations [DÉC P5.6-D1]

Recommandation : des **liens individuels plafonnés pour les agents** (≤ 10 000 personnes), un **capital social agrégé** pour les ménages pondérés.

**Types et création** :

| Type | Création | Plafond [PI] |
|---|---|---|
| Famille | Implicite dans le ménage ; lien parent-enfant conservé quand un jeune quitte le ménage (5.1) | non compté dans le plafond |
| Collègue | Même employeur (5.2) : tirage quotidien de 0,02 par collègue rencontré (3 tirages par jour) | 3 |
| Voisin | Même bâtiment ou bâtiments adjacents : 0,01 par jour × sociabilité | 3 |
| Ami | Même lieu de loisir à la même heure (C.3) : 0,05 × sociabilité moyenne des deux | 4 |

- **Plafond total** de liens hors famille : 6 par personne [PI]. Au-delà, le lien le plus faible est remplacé.
- **Intensité** ∈ [0, 1] : +0,1 à chaque interaction (même lieu, même heure), −0,02 par jour sans interaction [PI].
- **États** : actif (intensité ≥ 0,2), distendu (< 0,2), rompu (0, ou départ de la ville, ou décès 5.1). Un lien collègue devient ami s'il dépasse 0,6, ou disparaît en 10 jours après un changement d'emploi.
- **Stockage** : 6 emplacements par agent (identifiant de personne, type, intensité) : 10 000 × 6 = 60 000 entrées.
- **Ménages pondérés** : un capital social par ménage = moyenne des liens d'agents de même profil (âge, statut, quartier), mise à jour chaque jour.

### C.3 Activités

- **Créneaux** : temps libre = 24 h − travail ou école (5.2, 5.4) − trajets (5.5) − 8 h de sommeil.
- **Fréquence de sortie** par jour [PI] : `p = base × (0,5 + loisirs) × (0,6 + 0,8 × sociabilité) × budget_ok`, où `base` reprend les valeurs actuelles (0,16 le week-end, 0,10 sans emploi, 0,02 les jours ouvrés, `citizens.gd:675`) et `budget_ok` = 1, ou 0,4 si le reste à vivre est négatif (5.2).
- **Choix du lieu** : le score remplace « le plus proche de 6 tirés au sort » (`_pick_fun`, `citizens.gd:860`) :
  ```
  score = attrait(type, préférences) − coût_généralisé(5.5) ÷ 10 − 0,5 × surcharge + 0,3 × amis_présents
  ```
  Tirage par logit sur les 6 candidats (même nombre qu'aujourd'hui, donc même coût).
- **Capacité des lieux** [PI] : parc 60, place 80, grand parc 200, horloge 100, stade 2 000 (les jours d'événement), commerce selon sa surface (5.2). Au-delà, `surcharge` > 0.
- **Fréquentation** comptée par lieu et par heure : indicateur, et recettes des commerces (5.2).

### C.4 Équipements culturels et associatifs [DÉC P5.6-D4]

Recommandation : trois nouveaux types de bâtiments de service (identifiants libres après 27) :

| Type (nouveau) | Rôle | Capacité [PI] | Coût, entretien [PI] |
|---|---|---|---|
| Bibliothèque (28) | Activité calme ; + 0,02 par an démographique à `edu` des élèves du quartier (5.4) | 150 visiteurs | 3 500 / 120 |
| Salle des fêtes (29) | Activité, événements de quartier (C.8) | 300 | 5 000 / 150 |
| Maison des associations (30) | Participation (C.5) ; bénévoles de la soupe populaire | 200 membres | 2 500 / 80 |

Ils suivent les règles des institutions de 5.4 (effectifs, accès par le réseau, niveau 1 à 3).

### C.5 Participation associative

- Adhésion : tirage annuel (année démographique) `p = 0,15 × (0,5 + sociabilité) × accès_maison_des_associations` [PI], adultes et retraités.
- Un adhérent fait une activité associative par semaine de jeu [PI] ; elle compte comme une interaction (C.2) avec les autres adhérents du même lieu.
- Les adhérents fournissent les bénévoles de la soupe populaire : sa capacité = `bénévoles × 10` repas [PI] (elle n'a ni coût ni entretien aujourd'hui, `SVC` 23).
- Indicateur : taux de participation par quartier.

### C.6 Risque d'isolement

Pour chaque personne (agents) ou profil (ménages pondérés), chaque jour :
```
isolement = clamp(0,35 × (1 − liens_actifs / 3) + 0,2 × (1 − interactions_10_jours / 5)
                  + 0,15 × vit_seul + 0,15 × (âge ≥ 75) + 0,15 × accès_faible, 0, 1)   [PI]
```
- `accès_faible` = 1 si mobilité réduite ou sans voiture avec un accès aux services sous le seuil (5.5, C.8).
- Seuils : élevé ≥ 0,6, moyen ≥ 0,4.
- **Indicateur simulé**, affiché par quartier et par tranche d'âge, jamais comme « personne isolée » nommée.
- Effet : `santé` (5.4) −0,01 par jour en risque élevé [PI] ; dimension « relations » de la satisfaction.

### C.7 Satisfaction en sept dimensions [DÉC P5.6-D2]

Recommandation : sept dimensions par ménage (ou par bâtiment pour les ménages pondérés), puis une **satisfaction globale = moyenne pondérée**, **recalée** pour garder la moyenne actuelle.

Chaque dimension ∈ [0, 1] reprend les termes **existants** de `_fx_sat` (`city_life.gd:1300-1323`), regroupés :

| Dimension | Termes repris | Termes nouveaux |
|---|---|---|
| Sécurité | criminalité (−0,3), incendie (−0,3), couverture police et pompiers | agressions (5.4), délais d'intervention |
| Logement | — | qualité du logement (5.3), surpeuplement, taux d'effort, état Impayé ou Procédure |
| Emploi | chômage du quartier (−0,45), trajets (−0,25 × smoothstep 15–45 min) | emploi du ménage, adéquation qualification-poste (5.2) |
| Environnement | pollution (−0,4), bruit (−0,15), campements (−0,2), déchets et eaux usées (−0,15 chacun), couverture parcs | sensibilité au bruit (préférence) |
| Services | maladie (−0,2), couverture santé, école, bus, électricité (−0,35), eau (−0,3) | attentes à la clinique, liste d'attente scolaire (5.4), pannes |
| Relations | — | liens actifs, isolement, participation |
| Finances | — | reste à vivre, épargne, dette (5.2) |

**Poids** [PI] : sécurité 0,15, logement 0,15, emploi 0,15, environnement 0,15, services 0,15, relations 0,1, finances 0,15, modulés de ± 30 % par les préférences (bruit → environnement, prix → finances, sociabilité → relations, transport → part trajet de l'emploi).

**Globale** :
```
sat = clamp(base + _mood − 0,2 × exigence + Σ poids_d × (dim_d − 0,5) × k, 0, 1)
```
- `exigence` = `clamp(pop / EXPECT_POP)` (inchangé, réglage du 4 décembre) ; le plateau `_cov_sat` reste appliqué aux couvertures dans les dimensions.
- `base` et `k` sont **calibrés** pour que `_avg_sat` de la ville de référence (emplacement 3 et partie de `test_run`) reste à ± 3 points de la révision 17.
- `b.sat` reste écrit (moyenne des ménages du bâtiment) : toutes les lectures existantes (`_avg_sat`, demande, attractivité, départs, HUD) continuent de marcher.
- **Inertie** : chaque dimension suit sa cible à 20 % par jour [PI] (pas de saut brutal).

**Bâtiments non résidentiels** : la formule actuelle (`city_life.gd:1306-1312`) est gardée sous le nom « santé de l'activité » ; elle n'est pas une satisfaction d'habitants.

**Stress** (par ménage) : `stress = clamp(0,4 × (1 − finances) + 0,2 × précarité + 0,2 × trajets_longs + 0,2 × bruit_ressenti)` [PI]. Au-delà de 0,6 : besoin de soins + 20 % (5.4), probabilité de déménager + 30 % (5.3).

### C.8 Tensions locales et plaintes [DÉC P5.6-D3]

Recommandation : des **plaintes par quartier** avec cause, durée et conditions de résolution.

| Cause | Déclenchement (quartier) [PI] | Résolution |
|---|---|---|
| Bruit | Bruit moyen > 0,5 et dimension environnement < 0,4 pendant 3 jours | Bruit < 0,4 pendant 5 jours, ou mesure municipale (5.8) |
| Pollution | Pollution > 0,5 pendant 3 jours | Pollution < 0,4 pendant 5 jours |
| Stationnement | Échecs de stationnement > 20 % (5.5) | < 10 % pendant 5 jours |
| Insécurité | Criminalité > 0,4 ou 2 agressions en 5 jours | Criminalité < 0,3 pendant 5 jours |
| Campements | Personnes à la rue dans le quartier > 10 (5.3) | < 5 pendant 5 jours |
| Concurrence d'usage | Lieu de loisir en surcharge > 50 % des heures d'ouverture | Surcharge < 20 % |
| Services | Attente clinique > 5 jours ou liste d'attente scolaire > 10 % (5.4) | Retour sous le seuil |

- Une plainte a une **intensité** (part des ménages concernés) et une durée maximale de 30 jours [PI] ; non résolue, elle devient une **tension** (intensité × 2) qui baisse la dimension relations et l'humeur politique du quartier (5.8).
- Au plus 3 plaintes actives par quartier [PI] ; les plus intenses sont gardées.
- Effet sur la cohésion : `cohésion_q = moyenne des liens actifs × (1 − tensions_q)`.

### C.9 Événements collectifs

| Événement (nouveau) | Déclenchement | Effet [PI] |
|---|---|---|
| Fête de quartier | Le joueur (5.8) ou automatiquement 1 fois par mois si une salle des fêtes ou une place existe et que la cohésion > 0,5 | Interactions + participation ; relations + 0,05 dans le quartier pendant 3 jours ; bruit + 0,2 le soir |
| Match au stade | 2 fois par mois si stade (`L_STADIUM`, `city_data.gd:432`) | Fréquentation, trafic (5.5), recettes des commerces proches |
| Marché | Hebdomadaire, une place et ≥ 3 commerces dans le quartier | Ventes alimentaires + 10 % ; interactions |

Chaque événement publie `PublicEventStarted`, puis `PublicEventEnded` avec la fréquentation.

### C.10 Humeur politique `_mood`

`_mood` reste l'humeur générale issue des décisions (C.7, terme inchangé). Pour respecter la règle d'un seul écrivain (P4), les écritures de `missions.gd:656, 662, 775` passent par une fonction du module social (`social.add_mood`). La déclinaison par groupe et par quartier relève de 5.8.

---

## D. Données nécessaires

| Donnée | Valeur | Source |
|---|---|---|
| Préférences | 6 octets par personne | [PI] |
| Liens | 6 emplacements par agent ; probabilités C.2 | [PI] |
| Capacités des lieux | C.3 | [PI] |
| Nouveaux équipements | C.4 | [PI] |
| Poids des dimensions | C.7 | [PI], recalés sur la révision 17 |
| Seuils des plaintes | C.8 | [PI] |
| Termes repris | `city_life.gd:1300-1323`, `_cov_bonus` l. 1335 | existant |

Aucune source externe n'est citée.

---

## E. Structures et identifiants

| Structure | Clé | Champs | Sauvegardé |
|---|---|---|---|
| Personne | `pid` (5.1) | + `pref[6]` (octets), `assoc` (bool), `isol` (dérivé) | `pref`, `assoc` oui |
| Liens (agents) | `pid` | 6 × (`pid` cible, type, intensité) | oui |
| Capital social (ménages pondérés) | `hid` | valeur | non (recalculé) |
| Satisfaction | ménage, bâtiment | 7 dimensions, globale, stress | dimensions oui (pour l'inertie) |
| Lieu d'activité | `bid` | capacité, fréquentation par heure | jour courant non |
| Plainte (nouveau) | `cid` (registre) | quartier, cause, intensité, début, jours sous le seuil, état | oui |
| Événement collectif | `eid` (registre) | type, lieu, début, fin, fréquentation | en cours oui |

---

## F. Algorithmes et calculs

**Ordre dans l'horloge (P4).**
- 55 mobilité (5.5).
- 65 (nouveau) social : interactions de la veille → liens ; isolement ; participation ; plaintes ; événements collectifs.
- 70 indicateurs : satisfaction par dimension, globale, `b.sat`, `_avg_sat`.

**Interactions par co-présence.** Pendant la journée, chaque lieu (employeur, bâtiment, lieu de loisir, association) note les agents présents par heure dans un tampon. À la passe sociale : pour chaque lieu et chaque heure, au plus 3 paires tirées par agent présent [PI] → renforcement ou création de lien. Coût en O(agents), sans boucle sur toutes les paires.

**Satisfaction.** Calculée dans la passe d'effets urbains existante (`_fx_sat`, cadencée par heure simulée, P4-D1), avec les dimensions lues dans les modules qui en sont les écrivains (5.2 à 5.5). `_fx_sat` n'écrit plus que la satisfaction.

---

## G. Fonctions existantes à modifier

| Fonction | Lieu | Changement |
|---|---|---|
| `_fx_sat` | `city_life.gd:1273` (formule l. 1300-1304, pénalités l. 1313-1323, `b.sat` l. 1324) | Sept dimensions, poids, globale recalée ; non-résidentiel conservé |
| `_cov_bonus`, `_cov_sat` | `city_life.gd:1335, 1330` | Répartis dans les dimensions sécurité, services, environnement ; plateau gardé |
| Moyenne `_avg_sat` | `city_life.gd:65` | Inchangée (lit `b.sat`) |
| Lecteurs de `_avg_sat` | `city_life.gd:88, 340, 344` | Inchangés ; l'attachement (C.1) module les départs (l. 344) |
| Décroissance de `_mood` | `city_life.gd:232` | Inchangée |
| Écritures de `_mood` | `missions.gd:656, 662, 775` | Via `social.add_mood` |
| Sorties | `citizens.gd:673-683` | Fréquence selon préférences et budget |
| `_pick_fun` | `citizens.gd:860` | Score et logit, capacité, amis |
| HUD, Gestion, tableau de bord | `game_scene.gd:1336`, `gestion.gd:828, 1063`, `game_ui.gd:747` | Détail par dimension ; « Moral » garde la valeur globale |
| Catalogue `SVC` | `city_data.gd:438` | + types 28, 29, 30 |

---

## H. Nouveaux fichiers

| Fichier | Rôle | Écrit |
|---|---|---|
| `social.gd` | Préférences, liens, co-présence, isolement, participation, plaintes, événements collectifs, `add_mood` | liens, plaintes, événements, `_mood` |
| `satisfaction.gd` (ou section de `social.gd`) | Dimensions, poids, stress, recalage | dimensions, `b.sat` |

Recommandation : un fichier `social.gd` unique au départ, découpé si sa taille dépasse 800 lignes.

---

## I. Interactions avec les autres systèmes

| Dimension | Sens | Contenu |
|---|---|---|
| Démographie (5.1) | ↔ | Liens rompus par départ ou décès ; attachement freine les départs ; satisfaction → attractivité |
| Économie (5.2) | ↔ | Collègues ; budget loisirs ; fréquentation → ventes ; marchés |
| Logement (5.3) | ↔ | Voisins ; préférences dans la recherche ; stress → déménagement |
| Services (5.4) | ↔ | Dimension services ; isolement → santé ; bibliothèque → éducation ; bénévoles → soupe populaire |
| Mobilité (5.5) | ↔ | Activités → trajets ; accès → isolement ; matchs → trafic |
| Environnement (5.7) | → | Bruit, pollution → dimension environnement et plaintes |
| Gouvernance (5.8) | ↔ | Plaintes et tensions → humeur par quartier ; fêtes et mesures municipales |

---

## J. Événements déclencheurs

Format P4 : `kind/day/src/ids/vals/cause/text`.

| Événement (cahier §7) | Émis par | Quand |
|---|---|---|
| `RelationshipCreated` | social | Agrégé par jour et par type (pas un événement par lien) |
| `SocialActivityAttended` | social | Agrégé par jour et par lieu |
| `IsolationRiskChanged` | social | Part des personnes en risque élevé d'un quartier franchit 10 % ou 20 % [PI] |
| `NeighborhoodComplaint` | social | Nouvelle plainte ; `ComplaintResolved` et `TensionRaised` (nouveaux) ensuite |
| `PublicEventStarted` | social | Début d'un événement collectif ; `PublicEventEnded` à la fin |

---

## K. Conséquences immédiates et différées

| Cause | Immédiat | Différé |
|---|---|---|
| Nouveau parc ou salle des fêtes | Plus de possibilités d'activité | Liens, cohésion, satisfaction environnement et relations |
| Clinique saturée | Dimension services en baisse | Plainte, puis tension si non résolue |
| Licenciements | Dimensions emploi et finances en baisse | Stress, déménagements, liens collègues perdus, isolement |
| Quartier bruyant | Plainte bruit | Départ des personnes sensibles au bruit ; arrivée de personnes moins sensibles |
| Fête de quartier | Interactions | Liens et cohésion plus forts pendant quelques jours |
| Ville qui grandit | Exigence plus forte (inchangé) | Besoin de services et d'équipements |

---

## L. Sauvegardes et migrations

- **v11** ajoute : préférences et adhésion par personne, liens des agents, dimensions de satisfaction, plaintes, événements en cours.
- **Migration v10 → v11** :
  - Préférences tirées avec la graine de la partie.
  - Liens : aucun au chargement, puis amorçage rapide pendant 3 jours (probabilités × 5) [PI], pour ne pas afficher une ville d'isolés ; la dimension relations est neutre (0,5) tant que l'amorçage dure.
  - Dimensions initialisées depuis l'état chargé sans inertie, recalées pour que `b.sat` soit égal à la valeur sauvegardée à ± 0,02.
  - Aucune plainte au chargement.

---

## M. Interfaces et indicateurs

- **HUD** : « Moral » garde la valeur globale ; une infobulle montre les sept dimensions.
- **Onglet Vie sociale** (nouveau, Gestion) : satisfaction par dimension (ville, quartier), participation, interactions, risque d'isolement par âge, plaintes et tensions, fréquentation des équipements, événements à venir.
- **Fiche de logement** : dimensions du ménage, stress, liens actifs (nombre et types, sans noms inventés).
- **Couches de carte** : satisfaction par dimension, plaintes, isolement.
- **Chaîne de causes** (Gestion, `gestion.gd:828`) : la dimension la plus basse et son terme dominant (par exemple « Environnement : bruit de l'avenue »).

---

## N. Tests et critères d'acceptation

**Tests proposés, aucun exécuté dans cette phase.**

| ID | Objet | Critère |
|---|---|---|
| T-SOC-01 | Cahier §7 : un équipement augmente les activités | Parc ajouté → sorties du quartier en hausse sur 3 jours |
| T-SOC-02 | Cahier §7 : fréquentation selon accès et temps libre | Lieu plus loin ou week-end vs jour ouvré : fréquentation respectivement plus faible et plus forte |
| T-SOC-03 | Cahier §7 : les relations évoluent | Sur 10 jours : liens créés > 0, liens distendus > 0 ; aucun agent au-delà de 6 liens hors famille |
| T-SOC-04 | Cahier §7 : satisfaction multidimensionnelle | Pollution seule augmentée : seule la dimension environnement baisse nettement ; la globale baisse moins |
| T-SOC-05 | Non-régression du moral | `_avg_sat` de la ville de référence à ± 3 points de la révision 17 ; comportement A + B (exigence progressive) conservé |
| T-SOC-06 | Préférences bornées | Aucun poids modifié de plus de 30 % |
| T-SOC-07 | Isolement | Personnes de 75 ans et plus vivant seules sans accès : risque moyen > celui des 30–45 ans en couple |
| T-SOC-08 | Plainte et résolution | Bruit forcé → plainte en ≤ 3 jours ; bruit supprimé → résolution en ≤ 5 jours |
| T-SOC-09 | Tension | Plainte non résolue 30 jours → tension et baisse de l'humeur du quartier |
| T-SOC-10 | Participation | Maison des associations → adhésion en hausse ; capacité de la soupe populaire = bénévoles × 10 |
| T-SOC-11 | Un seul écrivain de `_mood` | Contrôle du code : aucune écriture hors `social.gd` et du chargement |
| T-SOC-12 | Coût | Passe sociale ≤ 4 ms avec 10 000 agents (machine de test, à refaire sur le PC du propriétaire) |
| T-SOC-13 | Migration v10 → v11 | Emplacement 3 chargé ; `b.sat` égal à la valeur sauvegardée à ± 0,02 |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Rechute du moral (problème déjà vécu : moral à 0–17 %, corrigé le 4 décembre) | Ville qui se vide | Recalage `base`, `k` ; T-SOC-05 obligatoire avant livraison ; inertie de 20 % par jour |
| Trop de plaintes | Bruit d'interface | 3 plaintes actives par quartier ; événements agrégés |
| Coût des liens | Passe sociale lourde | Plafond 6 ; tirages limités par lieu ; ménages pondérés agrégés |
| Préférences perçues comme des étiquettes | Gêne | Effets bornés, jamais affichés comme traits de caractère |
| Isolement lu comme un diagnostic | Mauvaise interprétation | Libellé « risque simulé » et affichage agrégé seulement |

**Limites.** Aucun calcul n'a été exécuté dans cette phase. Les paramètres [PI] seront calibrés en phases 7 et 8. Les effets environnementaux relèvent de 5.7 ; l'humeur par groupe et les mesures municipales, de 5.8.

---

## P. Points de décision

**Décidé le 10 décembre 2026 : recommandations retenues pour P5.6-D1 à P5.6-D4.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P5.6-D1** | Relations | A : liens individuels plafonnés (6 hors famille) pour les agents, capital social agrégé au-delà ; B : capital social agrégé seulement | **A** : demandé par le cahier (type, intensité, état, évolution) ; coût borné |
| **P5.6-D2** | Satisfaction | A : sept dimensions, globale = moyenne pondérée recalée sur la révision 17 ; B : dimensions affichées, formule globale actuelle inchangée | **A** : le cahier interdit de masquer les causes dans un score unique ; le recalage protège le réglage du 4 décembre |
| **P5.6-D3** | Tensions | A : plaintes par quartier avec cause, durée, résolution, puis tensions ; B : indicateurs seulement | **A** : donne au joueur des signaux d'action clairs |
| **P5.6-D4** | Culture et associations | A : trois nouveaux équipements (bibliothèque, salle des fêtes, maison des associations) ; B : lieux de loisir actuels seulement | **A** : comble SOC-02 et SOC-05 avec peu de code (règles des institutions de 5.4) |
