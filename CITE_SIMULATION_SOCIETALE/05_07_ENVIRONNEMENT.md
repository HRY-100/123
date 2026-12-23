# CITÉ — Phase 5.7 : Environnement et santé publique

Rédigé le 10 décembre 2026. Base : révision 17, phases 1 à 4 et 5.1 à 5.6 validées. Décisions déjà prises qui s'appliquent ici :
- **P4-D1** : effets urbains cadencés en temps simulé (une passe par heure simulée).
- **P5.4-D4** : santé individuelle abstraite ; **P5.4-D5** : pannes des réseaux.
- **P5.5** : émissions du trafic par véhicule-kilomètre et par quartier (C.9), copie du trafic.
- **P5.6-D2** : dimension « environnement » de la satisfaction ; plaintes bruit et pollution (P5.6-D3).

Aucun fichier source modifié.

Comme le demande le cahier §8, **ce modèle est indicatif** : une grille et une diffusion simplifiées, pas une simulation scientifique. Les « risques sanitaires » sont des indicateurs simulés, pas une causalité médicale.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante (lignes vérifiées sur la révision 17).
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

**Temps.**
- **Heure simulée** : émissions, diffusion de l'air, bruit de jour et de nuit (passe d'effets, P4-D1).
- **Jour** : météo, température, épisodes, exposition.
- **Mois calendaire** (`_month_index`, `city_data.gd:897`, mois depuis janvier 2027) : saisons. Une saison = 3 mois de jeu = 90 jours. Ce calendrier est distinct de l'année démographique de 5.1 (3 jours) : le climat suit le calendrier, la population suit les années démographiques.

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Grille | 64 × 64 cases (`N`), calques `_pollution` et `_noise` (`city_data.gd:668, 670`), `_cov` (l. 664) | Bonne résolution pour une première version |
| Pollution de l'air | Remise à zéro à chaque passe (`city_life.gd:962`), puis tampons en disque : industrie `0,35 × surface` rayon 6 (l. 987), centrale 1,2 rayon 8 (l. 990), décharge (l. 992), incinérateur (l. 994), épuration (l. 996), ordures et eaux usées non collectées (l. 1096) | **Instantanée** (aucune persistance), **sans vent**, sans trafic ni chauffage (ENV-01) ; la centrale pollue autant à vide qu'à pleine charge |
| Tampon | `_stamp` (`city_life.gd:1471`) : décroissance linéaire `1 − d / (r + 1)` | Simple et rapide |
| Bruit | Routes en cache (`city_life.gd:940-958`, autoroute l. 952, rues et avenues l. 954), industrie, stade (`_stamp(1…)`) | Pas d'écran bâti, pas de jour ou de nuit (ENV-03) |
| Verdure | Arbres des avenues (`_stamp(6…)`, `city_life.gd:956`) et parcs → couverture d'agrément n° 4 | Sans effet sur l'air, la chaleur ou l'eau (ENV-05) |
| Eau | `_water_use` et capacité des châteaux d'eau (`city_life.gd:1050-1084`) ; eaux usées raccordées ou non | Pas de pollution de l'eau ni des sols (ENV-02) |
| Énergie | `_power_use`, `POWER_CAP` par centrale | Consommation connue, émissions non liées |
| Météo | `weather.gd` : trois états (clair, nuageux, pluie), tirage aléatoire tous les 2 jours (`weather.gd:76`), effet visuel seulement | **A7** : aucun effet sur la simulation (ENV-06) ; pas de température ni d'épisode (ENV-07) |
| Terrain | `_terrain` : terre, eau, colline (`city_data.gd:780`, constantes l. 132-136) ; `_heights` (l. 788) | Base possible pour les crues et le relief |
| Effets | Valeur foncière −0,6 × pollution −0,2 × bruit (`city_life.gd:1219`) ; satisfaction (l. 1283-1284, 1300) ; maladie (l. 1291) | Liens existants à garder |
| Quartiers | `Q_SIZE 8` (`city_data.gd:529`) | Pas d'indicateur environnemental par quartier (ENV-09) |
| Risques | Incendie seulement | Pas d'inondation ni de sécheresse (ENV-10) |

---

## B. Objectifs fonctionnels

1. **Sources** : trafic, industrie, chauffage, chantiers, énergie, déchets ; émissions selon l'activité et la période.
2. **Propagation simplifiée** de l'air selon le vent, le relief et la distance, avec **persistance**.
3. **Eau et sols** : rejets, capacité de traitement, pollution locale persistante, dépollution.
4. **Bruit** selon l'intensité, la distance, les écrans bâtis et la période ; exposition des logements et des établissements sensibles.
5. **Climat et risques** : saisons, canicule, fortes pluies, inondation, sécheresse.
6. **Santé publique** : exposition × vulnérabilité → risques agrégés, reliés à la santé de 5.4.
7. **Nature et adaptation** : espaces verts, arbres, sols perméables, ombrage, rétention d'eau, corridors.
8. **Météo de simulation** séparée de l'affichage (corrige A7).

---

## C. Règles de simulation

### C.1 Sources d'émission

Émissions par case et par heure simulée, en unités de jeu [PI] :

| Source | Émission air | Bruit | Période |
|---|---|---|---|
| Industrie | `0,35 × surface × activité` (activité de l'entreprise, 5.2 ; reprend l. 987) | existant | jours ouvrés 6 h–22 h |
| Centrale | `1,2 × charge` (charge = consommation ÷ capacité de sa composante ; reprend l. 990) | faible | continue |
| Décharge, incinérateur, épuration | existant (l. 992-996) × niveau de remplissage | — | continue |
| Trafic | `0,15 × véh-km voiture + 0,6 × véh-km bus ou camion` (5.5, C.9) | selon le trafic par quartier | selon les heures |
| Chauffage (nouveau) | `0,02 × logements × besoin_chauffage × facteur_génération` ; facteur 1,3 (ancien), 1,0 (récent), 0,6 (nouvelle génération) [PI] | — | saison froide |
| Chantiers (nouveau) | `0,1` par case en chantier (`b.build > 0`), poussières | `0,3` rayon 3 | jours ouvrés 7 h–19 h |
| Déchets et eaux usées non collectés | existant (l. 1096) | — | continue |

`besoin_chauffage = clamp((16 − T_moyenne) / 16, 0, 1)` (température de C.5).

### C.2 Air : persistance et propagation [DÉC P5.7-D1]

Recommandation : un **champ persistant** sur la grille 64 × 64, mis à jour à chaque passe horaire.

```
A ← A × (1 − λ) + E                        (émissions de l'heure)
A ← diffusion(A, D) puis advection(A, vent)
```
- `λ` (dépôt et dispersion) = 0,08 par heure, × 2 par vent fort, × 3 sous la pluie (lessivage) [PI].
- **Diffusion** : moyenne pondérée avec les 4 voisines, `D = 0,15` [PI].
- **Advection** : une fraction `0,1 × vitesse du vent` (0 à 1) du contenu passe à la case sous le vent [PI].
- **Relief** : une case de colline (`T_HILL`) ne reçoit que 50 % du transfert depuis une case plus basse [PI] ; par vent nul, les fonds de vallée accumulent (λ divisé par 2).
- **Verdure** : une case à couverture d'agrément > 0,5 retient 10 % de plus par heure [PI].
- **Compatibilité** : `_pollution` reste le calque lu par la valeur foncière, la satisfaction et la vue thématique (l. 1560). Les coefficients sont **calés** pour que, sans vent et sans trafic ni chauffage, le champ à l'équilibre (`E / λ`, diffusé) ait la même moyenne que le tampon actuel sur la ville de référence, à ± 10 %.
- Coût : 4 096 cases × quelques opérations par heure simulée, moins d'une milliseconde estimée (à mesurer).

**Seuils indicatifs** de qualité de l'air (sans unité réelle) : bonne < 0,3, moyenne < 0,6, mauvaise ≥ 0,6 [PI].

### C.3 Eau et sols [DÉC P5.7-D4]

Recommandation : une **pollution des sols persistante** par case et une **qualité de l'eau** par plan d'eau.

- **Sols** (nouveau calque `_soil`) : + 0,002 par jour sous une industrie active, + 0,003 sous une décharge, + 0,001 sous un bâtiment non raccordé aux eaux usées [PI] ; décroissance naturelle 0,1 % par jour. Effets : une case polluée > 0,5 ne peut pas recevoir de logement neuf sans dépollution (coût 2 000 par case, durée 5 jours [PI], mesure de 5.8) ; agriculture − 30 % (5.2).
- **Plans d'eau** : composantes connexes de cases `T_WATER`. Qualité ∈ [0, 1] ; rejets d'eaux usées non traitées de la composante routière voisine (part des bâtiments sans `sewer`) et ruissellement des sols pollués (par forte pluie) ; épuration (`S_SEWAGE`) qui traite jusqu'à sa capacité ; récupération 1 % par jour [PI].
- **Eau potable** : si la qualité du plan d'eau le plus proche d'un château d'eau est < 0,4 et que la capacité d'épuration est dépassée, l'eau distribuée est « dégradée » : terme d'insalubrité (5.4, C.4) pour les logements servis.
- Indicateur « qualité de l'eau » par plan d'eau ; événement `WaterQualityChanged`.

### C.4 Bruit

- **Sources** : routes (existant, mis à l'échelle par le trafic réel du quartier, 5.5), industrie, stade les jours de match (5.6), chantiers, vie nocturne des commerces de loisirs (nouveau, 20 h–2 h, 0,15 rayon 2 [PI]).
- **Périodes** : bruit de jour (6 h–22 h) et de nuit (22 h–6 h), deux calques ; le bruit de nuit pèse le double dans l'exposition [PI].
- **Écrans bâtis** : après le tampon, une passe de propagation atténue le bruit de 30 % à chaque case traversée occupée par un bâtiment de 3 étages ou plus [PI] (approximation par un balayage dans les 4 directions, sans lancer de rayons).
- **Exposition** : part des logements et des établissements sensibles (écoles, cliniques, foyers) au-dessus de 0,5 de jour ou 0,35 de nuit [PI].

### C.5 Météo de simulation et saisons [DÉC P5.7-D2]

Recommandation : un module `climate.gd` (nouveau) qui **décide** la météo ; `weather.gd` ne fait plus que l'**afficher** (corrige A7).

- **Température moyenne du jour** [PI] : `T = 12 + 10 × sin(2π × (mois − 3,5) / 12) + bruit(±3)` ; amplitude jour-nuit 8 °C.
- **Pluie** : probabilité quotidienne 0,30 en hiver, 0,25 au printemps et en automne, 0,15 en été [PI] ; « forte pluie » si l'intensité tirée dépasse le 90ᵉ centile.
- **Vent** : direction et vitesse (0 à 1) tirées chaque jour, avec persistance (60 % de chances de garder la veille) [PI].
- `weather.state` (clair, nuageux, pluie) est déduit de l'état de simulation ; le réglage « météo automatique » (`weather.auto`, `weather.gd:13`) devient un réglage d'affichage, l'état simulé reste déterministe (graine de la partie).

### C.6 Climat et risques [DÉC P5.7-D3]

| Épisode | Déclenchement [PI] | Effets |
|---|---|---|
| **Canicule** | En été, T max > 33 °C 3 jours de suite (probabilité d'un épisode : 15 % par été) | Îlot de chaleur (C.7) ; risque sanitaire des 75 ans et plus, des personnes isolées (5.6) et à la rue (5.3) ; demande d'électricité + 15 % (pannes 5.4) ; satisfaction ; `HeatwaveStarted` |
| **Fortes pluies et inondation** | Forte pluie ; risque par case = proximité de l'eau × (1 − perméabilité) × (1 − hauteur relative) | Cases à risque > 0,6 inondées 1 jour : PV des bâtiments − 10 (D2), routes bloquées (5.5), insalubrité ; `FloodRiskChanged` |
| **Sécheresse** | En été, 20 jours sans pluie | Capacité des châteaux d'eau − 30 %, parcs moins efficaces, risque d'incendie × 1,5 (`dispatch`) |

- Réglage de difficulté « Épisodes climatiques : Désactivés / Réduits / Normaux », **« Réduits » par défaut** (même logique que P5.1-D2 et P5.4-D5) : fréquence et intensité divisées par 2.
- Grâce : aucun épisode pendant les 30 premiers jours ni sous 500 habitants (même grâce que 5.1).

### C.7 Nature et adaptation

- **Perméabilité** par case (calculée) : 1 pour la terre libre, les parcs, les champs ; 0,3 pour les jardins des logements anciens ; 0 pour les routes et les bâtiments denses [PI].
- **Îlot de chaleur** : `ΔT = +2 × densité_bâtie − 1,5 × verdure − 0,5 × proximité_eau` °C [PI], appliqué à la température du jour par case.
- **Arbres et parcs** : verdure (couverture n° 4) qui réduit l'air (C.2), la chaleur (ΔT) et un peu le bruit (− 10 %) ; augmente la perméabilité.
- **Corridors** : indicateur = taille de la plus grande composante connexe de cases vertes ÷ cases vertes [PI].
- **Leviers** (détaillés en 5.8) : plantations, désimperméabilisation, bassins de rétention (réduisent le risque d'inondation de leur quartier de 50 % [PI]), rénovation thermique (facteur de chauffage de la génération ancienne ramené à 1,0).

### C.8 Santé publique

**Exposition** par personne (ou par bâtiment pour les ménages pondérés), chaque jour :
```
expo = 0,4 × air + 0,2 × bruit_nuit + 0,2 × chaleur_excès + 0,2 × eau_dégradée      [PI]
```
- `chaleur_excès = clamp((T_case − 30) / 8, 0, 1)` pendant une canicule.

**Vulnérabilité** : âge (< 5 ans, ≥ 75 ans), santé (5.4), isolement (5.6), précarité (5.3) : `vuln = 1 + 0,5 × (âge vulnérable) + 0,5 × (1 − santé) + 0,3 × isolement` [PI].

**Effet** : la probabilité de besoin de soins de 5.4 (C.4) utilise `expo` à la place des termes pollution et insalubrité : `p = base(âge) × (1 + 2 × expo × vuln + 0,8 × précarité)`. L'ancienne formule `b.sick` (`city_life.gd:1291`) reste dérivée pour l'affichage (décision 5.4).

**Indicateur** « risque sanitaire simulé » par quartier = moyenne de `expo × vuln`, avec la mention « indicateur simulé ». Événement `HealthRiskChanged` quand un quartier franchit 0,3 ou 0,5 [PI].

---

## D. Données nécessaires

| Donnée | Valeur | Source |
|---|---|---|
| Émissions existantes | `city_life.gd:987-996, 1096` | existant |
| Trafic | 0,15 et 0,6 par véh-km | 5.5 |
| Chauffage, chantiers, vie nocturne | C.1, C.4 | [PI] |
| λ, D, advection | 0,08 ; 0,15 ; 0,1 × vent | [PI], calés sur la révision 17 |
| Sols, eau | C.3 | [PI] |
| Températures, pluie, vent | C.5 | [PI], ordre de grandeur d'un climat tempéré |
| Seuils de canicule, inondation, sécheresse | C.6 | [PI] |
| Îlot de chaleur, perméabilité | C.7 | [PI] |
| Exposition, vulnérabilité | C.8 | [PI] |

Aucune source externe n'est citée ; les valeurs climatiques sont des ordres de grandeur à régler en jeu.

---

## E. Structures et identifiants

| Structure | Clé | Champs | Sauvegardé |
|---|---|---|---|
| Calque air `_pollution` | case | persistant | oui (nouveau : aujourd'hui recalculé) |
| Calques bruit jour et nuit | case | recalculés | non |
| Calque sols `_soil` (nouveau) | case | pollution persistante | oui |
| Perméabilité, îlot de chaleur | case | recalculés | non |
| Plan d'eau (nouveau) | identifiant de composante | qualité | oui (qualité par composante, recalculée si le terrain change) |
| État climatique (nouveau) | ville | T du jour, pluie, vent, jours secs, épisode en cours et fin | oui |
| Exposition | personne ou bâtiment | `expo` | non |
| Indicateurs de quartier | quartier | air, bruit, eau, chaleur, risque | non |

---

## F. Algorithmes et calculs

**Ordre.**
- Passe horaire d'effets urbains (P4-D1) : émissions → air (dépôt, diffusion, advection) → bruit jour ou nuit → couvertures (existant).
- Horloge quotidienne (P4) : 15 (nouveau) climat : météo du jour, épisodes ; 40 démographie (santé à long terme) ; 45 services (besoins de soins avec `expo`) ; 75 (nouveau) environnement : sols, plans d'eau, exposition, indicateurs de quartier.

**Diffusion et advection** : deux tampons de 4 096 flottants alternés (pas d'allocation par passe). Advection par décalage entier dans la direction dominante (4 directions), fraction proportionnelle au vent.

**Inondation** : à chaque forte pluie, pour chaque case voisine (≤ 3 cases) d'une case d'eau : `risque = (1 − d / 4) × (1 − perm) × (1 − h_rel)`, avec `h_rel` = (hauteur − hauteur de l'eau) ÷ 10 m, borné [PI].

---

## G. Fonctions existantes à modifier

| Fonction | Lieu | Changement |
|---|---|---|
| `_fx_coverage` | `city_life.gd:927` (remise à zéro de l'air l. 962, bruit routier l. 940-958) | Air persistant (plus de remise à zéro) ; bruit routier pondéré par le trafic ; deux calques de bruit |
| `_fx_stamp_buildings` | `city_life.gd:965` (sources l. 987-996) | Émissions selon l'activité et la charge ; chauffage ; chantiers ; vie nocturne |
| Tampon des déchets non collectés | `city_life.gd:1096` | Vers l'air et les sols |
| `_stamp` | `city_life.gd:1471` | Inchangé (sert aussi aux émissions) |
| `_fx_land` | `city_life.gd:1214` (l. 1219) | Inchangé ; lit le champ persistant |
| `_fx_sat` | `city_life.gd:1273` (l. 1283-1284) | Dimension environnement (5.6) avec bruit de nuit et chaleur |
| Formule `sick` | `city_life.gd:1291` | Dérivée (5.4) ; l'exposition passe par C.8 |
| `_fx_networks` | `city_life.gd:1013` (consommation l. 1050-1084) | Demande d'électricité selon la saison et la canicule ; capacité d'eau selon la sécheresse |
| Vue thématique pollution | `city_life.gd:1560` | Inchangée ; nouvelles vues bruit de nuit, sols, chaleur, risque d'inondation |
| `weather._process_inner` | `weather.gd:71` (tirage l. 76) | Lit l'état de `climate.gd` au lieu de tirer au hasard |

---

## H. Nouveaux fichiers

| Fichier | Rôle | Écrit |
|---|---|---|
| `climate.gd` | Température, pluie, vent, saisons, épisodes | état climatique |
| `environment.gd` | Émissions, champ d'air, bruit jour et nuit, sols, plans d'eau, îlot de chaleur, perméabilité, exposition, indicateurs | `_pollution`, `_noise`, `_soil`, qualité de l'eau |

Les calques restent dans `game` (lus par l'affichage), mais un seul module les écrit : `environment.gd` (P4).

---

## I. Interactions avec les autres systèmes

| Dimension | Sens | Contenu |
|---|---|---|
| Démographie (5.1) | ← → | Âges vulnérables ; santé → mortalité ; attractivité des quartiers |
| Économie (5.2) | ← → | Activité des industries → émissions ; agriculture sur sols pollués ; énergie |
| Logement (5.3) | ← → | Génération → chauffage ; inondation → PV ; air et bruit → valeur foncière |
| Services (5.4) | ← → | Exposition → besoins de soins ; canicule → demande d'électricité et pannes ; eau dégradée |
| Mobilité (5.5) | ← → | Trafic → émissions et bruit ; inondation → routes bloquées |
| Vie sociale (5.6) | ← → | Dimension environnement ; plaintes bruit et pollution ; isolement → vulnérabilité |
| Gouvernance (5.8) | ↔ | Plantations, dépollution, rétention, rénovation thermique, zones à faibles émissions |

---

## J. Événements déclencheurs

Format P4 : `kind/day/src/ids/vals/cause/text`.

| Événement (cahier §8) | Émis par | Quand |
|---|---|---|
| `EmissionProduced` | environment | Agrégé par jour et par type de source (pas par case) |
| `PollutionThresholdExceeded` | environment | Un quartier passe en qualité « mauvaise » ; levé au retour |
| `HeatwaveStarted` | climate | Début d'une canicule ; `HeatwaveEnded` à la fin |
| `FloodRiskChanged` | climate, environment | Forte pluie annoncée ; inondation effective |
| `WaterQualityChanged` | environment | Un plan d'eau franchit 0,4 ou 0,7 [PI] |
| `HealthRiskChanged` | environment | Un quartier franchit 0,3 ou 0,5 de risque simulé |
| `DroughtStarted` (nouveau) | climate | 20 jours sans pluie en été |

---

## K. Conséquences immédiates et différées

| Cause | Immédiat | Différé |
|---|---|---|
| Nouvelle zone industrielle | Émissions | Air dégradé sous le vent, sols pollués, plaintes, baisse de la valeur foncière |
| Vent fort, pluie | Air plus propre | — |
| Hiver | Chauffage | Air dégradé dans les quartiers anciens |
| Canicule | Chaleur, demande d'électricité | Soins en hausse, pannes possibles, quelques décès plafonnés (5.1) |
| Forte pluie | Inondation des bas quartiers | Bâtiments abîmés, routes coupées, insalubrité |
| Parc ou plantation | Verdure | Air, chaleur et ruissellement réduits localement |
| Épuration ajoutée | Rejets traités | Qualité de l'eau qui remonte lentement |

---

## L. Sauvegardes et migrations

- **v11** ajoute : champ d'air persistant, calque des sols, qualité des plans d'eau, état climatique.
- **Migration v10 → v11** :
  - Air : initialisé à la valeur d'équilibre calculée depuis les sources (sans vent), donc proche de l'actuel.
  - Sols : estimés par `0,2 × années de présence` sous les industries et décharges existantes, borné à 0,4 [PI] (l'âge des bâtiments est connu depuis 5.3).
  - Plans d'eau : qualité initiale = 1 − part des bâtiments non raccordés de la composante voisine × 0,5.
  - Climat : état du jour tiré avec la graine de la partie et `_month_index`.

---

## M. Interfaces et indicateurs

- **Onglet Environnement** (nouveau, Gestion) : qualité de l'air indicative, exposition au bruit (jour, nuit), qualité de l'eau, surface végétalisée, énergie (consommation, part par source), population exposée, risque sanitaire simulé ; par quartier.
- **Bandeau météo** : température, pluie, vent (flèche), épisode en cours et alerte.
- **Vues de carte** : air (existante), bruit de nuit, sols, chaleur, risque d'inondation, perméabilité.
- Mention « indicateur simulé » sur toutes les valeurs de risque.

---

## N. Tests et critères d'acceptation

**Tests proposés, aucun exécuté dans cette phase.**

| ID | Objet | Critère |
|---|---|---|
| T-ENV-01 | Cahier §8 : une zone industrielle augmente les émissions | Industrie ajoutée → émissions de la ville et air local en hausse |
| T-ENV-02 | Cahier §8 : vent et distance modulent l'exposition | Vent d'ouest : air plus dégradé à l'est de la source qu'à l'ouest, et décroissant avec la distance |
| T-ENV-03 | Cahier §8 : l'indicateur de risque des exposés évolue | Habitants sous le vent : `expo` et risque simulé en hausse sur 5 jours |
| T-ENV-04 | Cahier §8 : les espaces verts réduisent des effets locaux | Parc ajouté → air et ΔT de chaleur en baisse dans le rayon |
| T-ENV-05 | Persistance | Source supprimée → l'air baisse progressivement (pas en une passe) |
| T-ENV-06 | Calage | Sans vent ni trafic ni chauffage : air moyen à ± 10 % du tampon de la révision 17 |
| T-ENV-07 | Météo de simulation (A7) | Même graine → même suite météo ; l'affichage suit l'état simulé |
| T-ENV-08 | Canicule | Épisode forcé → demande d'électricité + 15 %, besoins de soins des 75 ans et plus en hausse |
| T-ENV-09 | Inondation | Forte pluie forcée → seules les cases basses et imperméables près de l'eau sont inondées ; bassin de rétention → risque réduit |
| T-ENV-10 | Écrans bâtis | Bruit derrière une rangée d'immeubles ≥ 3 étages < bruit à même distance sans immeubles |
| T-ENV-11 | Eau | Eaux usées non traitées → qualité du plan d'eau en baisse ; épuration → remontée |
| T-ENV-12 | Réglage « Désactivés » | Aucun épisode climatique en 360 jours |
| T-ENV-13 | Coût | Passe air et bruit ≤ 2 ms par heure simulée (machine de test, à refaire sur le PC du propriétaire) |
| T-ENV-14 | Migration v10 → v11 | Emplacement 3 chargé ; air moyen du premier jour à ± 10 % de la révision 17 |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Changement d'équilibre de l'air | Valeur foncière et satisfaction déplacées | Calage (T-ENV-06, T-ENV-14) |
| Épisodes frustrants | Pertes subies | « Réduits » par défaut, grâce, alertes à l'avance (prévision à 1 jour) |
| Interprétation médicale | Confusion | Mention « indicateur simulé » ; pas de chiffres présentés comme réels |
| Hauteurs du terrain approximatives pour les crues | Zones inondables peu crédibles | Risque borné aux 3 cases près de l'eau ; vue de risque pour que le joueur voie la règle |
| Coût de la passe horaire | Image ralentie | Tampons alternés, pas d'allocation ; mesure en 7.2 |

**Limites.** Aucun calcul n'a été exécuté dans cette phase. Modèle indicatif, non scientifique. Les paramètres [PI] seront calibrés en phases 7 et 8. Les politiques d'adaptation et leur coût relèvent de 5.8.

---

## P. Points de décision

**Décidé le 10 décembre 2026 : recommandations retenues pour P5.7-D1 à P5.7-D4.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P5.7-D1** | Air | A : champ persistant avec dépôt, diffusion et vent, calé sur la révision 17 ; B : tampons instantanés actuels, plus le trafic | **A** : demandé par le cahier (vent, distance) ; coût faible |
| **P5.7-D2** | Météo | A : `climate.gd` décide (saisons, température, pluie, vent), `weather.gd` affiche ; B : météo visuelle seulement | **A** : corrige A7 et rend possibles les épisodes |
| **P5.7-D3** | Risques climatiques | A : canicule, inondation, sécheresse, réglage « Réduits » par défaut ; B : canicule seulement | **A** : demandé par le cahier ; jouable grâce au réglage et à la grâce |
| **P5.7-D4** | Eau et sols | A : pollution des sols persistante et qualité par plan d'eau, dépollution ; B : indicateurs sans persistance | **A** : le cahier demande des pollutions persistantes et des mécanismes de dépollution |
