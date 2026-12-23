# CITÉ — Phase 5.5 : Mobilité et transports

Rédigé le 10 décembre 2026. Base : révision 17, phases 1 à 4 et 5.1 à 5.4 validées. Décisions déjà prises qui s'appliquent ici :
- **P4** : horloge, registre, grand livre, bus d'événements ; **copie du trafic** publiée par `city_sim` à la fin de chaque tâche de fond (corrige A9, `04_ARCHITECTURE_CIBLE.md`).
- **P5.1** : table des personnes (âge, statut) ; agents visibles ≤ 10 000, ménages pondérés au-delà.
- **P5.2** : budget du ménage avec un poste « transport » (voiture 180 €, transport en commun 40 €, deux-roues ou marche 15 € par personne qui se déplace) ; recrutement selon le temps de trajet ; stocks et prix par secteur.
- **P5.4-D3** : accès aux services par distance sur le réseau ; P5.4-D4 : consultations de santé.

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante (lignes vérifiées sur la révision 17).
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

**Temps.**
- **Heure simulée** : trajets, attentes aux arrêts, livraisons.
- **Jour** : bilans de trafic, congestion par quartier, accessibilité.
- **Mois de jeu** : réévaluation du mode habituel, possession de voiture, tarifs.

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Motifs | `enum { P_WORK, P_SCHOOL, P_SHOP, P_LEISURE, P_HOME }` (`citizens.gd:36`) | Pas de motif santé ni démarches (MOB-05) |
| Modes | `enum { FOOT, CAR, BUS, BIKE, TAXI }` (`citizens.gd:35`), `MODE_NAMES` (l. 38) | Les cinq modes existent (MOB-07) |
| Génération des trajets | `_step_agent` (`citizens.gd:655`) : départ au travail ou à l'école dans la fenêtre `_start` + 1,5 h (l. 663-671) ; sorties entre 9 h 30 et 20 h 30 avec une probabilité 0,16 / 0,10 / 0,02 (l. 673-683) | Correct ; horaires fixes ; pas de lien avec les heures d'ouverture |
| Choix du mode | `_pick_mode` (`citizens.gd:412-439`) : **tirages aléatoires** pondérés par la durée et l'existence d'une ligne ; par exemple 64 % de voiture au-delà de 8 minutes | Ni coût, ni comparaison des temps, ni voiture du ménage ; un mode peut être choisi sans être disponible (taxi toujours possible) (MOB-06) |
| Durée de trajet | `_minutes` (`citizens.gd:786`) : `5 + cases × 12 m × 8 / _speed / 60`, −20 % si couverture bus ; `_speed` = vitesse moyenne du trafic (`citizens.gd:590`) | Même durée pour tous les modes ; la congestion agit sur la ville entière, pas par quartier |
| Cache des durées | `_cmin` recalculé quand `routes.version` change (`_refresh_cmin`, `citizens.gd:1008`) | Bon principe (cahier §6 : cache tant que le réseau ne change pas) |
| Émission | `_emit` (`citizens.gd:882`) : comptage `_trips[motif][mode]`, voyageur de bus vers `fleet.add_passenger`, voitures vers `city_sim.push_trip`, piétons vers `peds.push_trip` | Sépare déjà la demande (citizens) et la simulation physique (city_sim, fleet, peds) |
| Stationnement | `_reserve_park` (`citizens.gd:960`), `PARK_SEARCH_MIN 8` (l. 43) | Correct (MOB-16) |
| Bus | `fleet.gd` : lignes en boucle, `BUS_CAP 80` (l. 25), abandon après `GIVE_UP_H 1` h (l. 26, `_expire_waiting` l. 599) ; nombre de bus par ligne `clamp(longueur / 25 × budget + 1, 1, 4)` (`fleet.gd:225`) ; `link` (l. 509) : une seule ligne, arrêts à ≤ `BUS_WALK 6` cases | Pas de tarif, pas de fréquence réglable, pas de correspondance (MOB-08) |
| Livraisons | `_spawn_truck` (`fleet.gd:341`) : d'une usine ou du bord de carte vers un commerce tiré au hasard ; `MAX_TRUCKS 30` (l. 20) | Visuel, non relié aux stocks (MOB-09) |
| Congestion | `city_sim` : `stat_avg_speed`, `stat_stopped` (l. 145-146), `stat_junction_wait` (l. 98) ; `summary` (l. 210) | Mesures globales (MOB-10) |
| Véhicules | Cible `clamp(pop × 0,4 + 40, 40, 6000)` (`city_life.gd:875`) | Nombre de voitures dessinées, indépendant des trajets réels en voiture |
| Bruit routier | `_stamp(1, …)` sur les routes (`city_life.gd:952, 954`) | Pas d'émissions d'air du trafic (MOB-15) |
| Accidents | `_new_accident` (`dispatch.gd:215`) lit `sim._v_on`, `sim._v_seg` du thread de trafic | **A9** : lecture non synchronisée ; corrigée par la copie du trafic (P4) |
| Desserte bus | `_fx_bus_cover` (`city_life.gd:1000`) : couverture n° 5 | Utilisée par la valeur foncière et les durées |

---

## B. Objectifs fonctionnels

1. **Demande issue des activités** : travail, école, santé, achats, loisirs, démarches ; horaires liés aux activités et aux heures d'ouverture (5.2, 5.4).
2. **Choix modal** par comparaison du temps, du coût, du confort et de la capacité ; **un mode indisponible n'est jamais choisi** (cahier §6).
3. **Voiture du ménage** : la possession conditionne le mode voiture et le budget (5.2).
4. **Transport collectif** : lignes, arrêts, fréquence, capacité, correspondance, tarif, ponctualité ; la surcharge pèse sur le choix et la satisfaction.
5. **Congestion locale** : temps de trajet selon la congestion du quartier traversé ; la copie du trafic (P4) remplace les lectures directes.
6. **Logistique** : livraisons issues des stocks des commerces (5.2) ; un retard crée une rupture.
7. **Accessibilité équitable** : accès aux emplois et services pour les ménages sans voiture, les personnes âgées et les personnes à mobilité réduite.
8. **Émissions et accidents** selon le trafic réel (lien 5.7).

---

## C. Règles de simulation

### C.1 Génération des trajets

Motifs : `P_WORK, P_SCHOOL, P_SHOP, P_LEISURE, P_HOME` (existants), puis **`P_HEALTH`, `P_ADMIN`** (nouveaux, ajoutés **en fin** d'énumération pour garder les indices des tableaux sauvegardés).

| Motif | Qui | Quand | Destination |
|---|---|---|---|
| Travail | Actif occupé (5.1 statut 3) | Jours ouvrés, départ `_start` (existant) ; poste de nuit possible si l'entreprise le demande (5.2) | Son poste |
| École | Élève (statut 1) | Jours ouvrés, avant 8 h 30 | École affectée (5.4) |
| Santé | Personne en file de clinique (5.4) | Le jour de sa consultation, heures d'ouverture | Clinique affectée |
| Achats | Tous sauf 0–10 ans seuls | 9 h 30–20 h 30 (existant), probabilité liée au budget « alimentation » du ménage (5.2) | Commerce ouvert le plus attractif (existant `_pick_fun`, `citizens.gd:860`) |
| Loisirs | Tous | Soirées et week-end (existant) | Parc, place, commerce de loisirs |
| Démarches | Adultes | 1 fois par mois en moyenne [PI], jours ouvrés | Mairie ou service public le plus proche |
| Retour | Tous | Fin d'activité | Domicile |

Les personnes hors agents (ménages pondérés) produisent des trajets comptés avec leur poids, comme aujourd'hui (`scale` dans `_emit`).

### C.2 Possession de voiture [DÉC P5.5-D2]

Recommandation : un champ `cars` (0, 1 ou 2) par ménage (nouveau).

- Révisé chaque mois et à chaque déménagement.
- Probabilité de posséder au moins une voiture [PI] :
  ```
  p1 = clamp(0,25 + 0,5 × (revenu par UC / 2 000) − 0,25 × densité + 0,15 × (adultes − 1) − 0,2 × desserte_bus, 0,05, 0,95)
  ```
  `densité` = génération du bâtiment ÷ 2 (0 à 1) ; `desserte_bus` = couverture n° 5 du logement.
- Seconde voiture : `p2 = p1 × 0,4` si deux adultes actifs et plus de 1 500 €/UC [PI].
- Coût dans le budget (5.2) : **par voiture** possédée, 180 € par mois (remplace « 180 € par personne qui se déplace en voiture », plus juste : le coût fixe dépend de la possession).
- Une voiture vendue quand le ménage entre en état Impayé (5.3) ; pas d'achat pendant la précarité.

### C.3 Disponibilité des modes

Un mode n'est **jamais** proposé s'il est indisponible :

| Mode | Disponible si |
|---|---|
| Marche | Toujours, si la durée ≤ 60 min |
| Deux-roues | Âge ≥ 11 ans, pas de mobilité réduite, durée ≤ 45 min |
| Voiture | Âge ≥ 18 ans, le ménage a une voiture non prise par un autre membre ; ou passager (enfant déposé) |
| Bus | `fleet.link` trouve une liaison (une ou deux lignes, C.5) et le dépôt existe |
| Taxi | Coût ≤ 5 % du revenu mensuel du ménage par trajet [PI] ; taxis présents (existant) |

### C.4 Choix modal [DÉC P5.5-D1]

Recommandation : un **choix par utilité** (modèle logit) avec un **mode habituel** pour les trajets réguliers.

**Coût généralisé** d'un mode m pour un trajet (en minutes équivalentes) :
```
C(m) = t_accès + t_attente + t_trajet × confort(m) + coût(m) ÷ valeur_temps + pénalité_surcharge
```

| Terme | Marche | Deux-roues | Voiture | Bus | Taxi |
|---|---|---|---|---|---|
| Vitesse | 1,3 m/s | 4,5 m/s | vitesse du quartier (C.6) | `BUS_SPEED 9` m/s (`fleet.gd:22`) avec arrêts | vitesse du quartier |
| Accès | 0 | 1 min | stationnement (existant : 8 min si pas de place) | marche jusqu'à l'arrêt | 3 min |
| Attente | 0 | 0 | 0 | demi-intervalle entre bus (C.5) | 0 |
| Confort [PI] | 1,2 | 1,1 | 1,0 | 1,15 assis, 1,4 si charge > 80 % | 0,9 |
| Coût [PI] | 0 | 0 | 0,25 € par km | tarif (C.5) | 2 € + 1,5 € par km |

- Distances « réelles » : `cases × 12 m × 8` (même facteur 8 que `_minutes`, `citizens.gd:786` : la carte est une ville en réduction).
- `valeur_temps` = revenu horaire du ménage par UC × 0,5 [PI] (€ par minute après conversion).
- Probabilité : `P(m) = exp(−θ × C(m)) / Σ exp(−θ × C(k))` sur les modes disponibles, `θ = 0,15` [PI] ; tirage avec le générateur déterministe de la simulation.
- **Mode habituel** : pour le travail et l'école, le mode tiré est mémorisé (`mode` dans la table des personnes). Il est réévalué chaque mois, ou tout de suite après un événement : déménagement, changement d'emploi, nouvelle ligne, voiture vendue, `NetworkChanged`. Le budget transport de 5.2 utilise ce mode habituel.
- Achats, loisirs, santé, démarches : choix à chaque trajet.

Effet attendu : une ligne de bus rapide et peu chère fait baisser la part de la voiture **parce que** son coût généralisé baisse (scénario X-04 du cahier).

### C.5 Transport collectif [DÉC P5.5-D3]

- **Lignes et arrêts** : inchangés (outil existant, boucles, `fleet.rebuild`, `fleet.gd:166`).
- **Fréquence** : le joueur règle le **nombre de bus par ligne** (1 à 8 [PI]) au lieu de la formule `clamp(longueur / 25 × budget + 1, 1, 4)` (`fleet.gd:225`). Le total reste borné par `MAX_BUSES 40` (`fleet.gd:19`) et par les conducteurs du dépôt (P5.4-D2). Intervalle = durée du tour ÷ nombre de bus.
- **Capacité** : `BUS_CAP 80` (existant). Charge > 100 % : les voyageurs restent à l'arrêt (existant) ; abandon après `GIVE_UP_H` (existant), compté.
- **Correspondance** : `link` cherche d'abord une ligne directe, puis deux lignes qui partagent un arrêt ou ont deux arrêts à ≤ 2 cases [PI] ; pénalité de 5 minutes [PI] par correspondance.
- **Tarif** : réglé par le joueur, par défaut 1,50 € par trajet [PI] ; 0 = gratuité. Abonnement mensuel = 30 × tarif plafonné à 40 € (le chiffre de 5.2). Recettes encaissées par le grand livre, catégorie `transport`, à l'échelle de jeu avec le facteur `ECHELLE_SOCIALE` de 5.4 (même raison d'échelle : P5.4-D1).
- **Ponctualité** : pour chaque passage à un arrêt, retard = heure réelle − heure théorique (tour à vide ÷ nombre de bus). Indicateur « part des passages à l'heure (retard < 2 min) ».

### C.6 Congestion et temps de trajet [DÉC P5.5-D4]

Recommandation : un **facteur de congestion par quartier** (64 quartiers, `Q_SIZE 8`), tiré de la copie du trafic.

- Chaque jour (et chaque heure simulée pour l'affichage) : `vitesse_q` = vitesse moyenne des véhicules du quartier dans la copie ; `congestion_q = 1 − vitesse_q / vitesse_libre`.
- Durée d'un trajet en voiture, taxi ou bus = somme, sur les quartiers traversés par le chemin, de `longueur ÷ vitesse_q`. Les chemins restent ceux de `routes.gd` (recherche en largeur, `routes.gd:121`), mis en cache par version du réseau ; seules les vitesses changent.
- La vitesse unique `_speed` (`citizens.gd:590`) est gardée comme valeur de secours quand moins de 20 véhicules circulent (existant).
- **Incidents** : un accident (épave, `fleet.add_wreck`, `fleet.gd:714`) ou un chantier marque la cellule comme bloquée dans la copie. Les nouveaux itinéraires de voitures, de secours et de livraisons la contournent (le champ de distance `routes.field`, `routes.gd:104`, est recalculé sans elle) ; ceux qui y sont déjà attendent. Cela répond au test du cahier « un incident retarde itinéraires, secours et livraisons ».
- **Voitures dessinées** : la cible `pop × 0,4 + 40` (`city_life.gd:875`) devient le nombre de trajets en voiture en cours (bornes inchangées), donc le choix modal agit sur la congestion visible.

### C.7 Logistique [DÉC P5.5-D5]

Recommandation : des **livraisons reliées aux stocks** de 5.2.

- Chaque commerce a un stock (5.2). Quand il passe sous 3 jours de ventes [PI], une commande est créée : source = entreprise industrielle de la ville qui a du stock, sinon importation par le bord de carte (règle existante de `_spawn_truck`, `fleet.gd:353-370`).
- Un camion représente un lot (10 unités de stock [PI]). Le nombre de camions visibles reste borné par `MAX_TRUCKS 30` ; au-delà, les lots sont livrés sans camion visible, avec la même durée calculée.
- Délai théorique = durée du trajet à vitesse libre + 30 min de chargement [PI]. Livraison « à l'heure » si le retard est < 50 % du délai.
- Retard ou échec (pas de chemin, incident) : `DeliveryFailed` ; le commerce peut tomber en rupture, ses ventes baissent (5.2).

### C.8 Accessibilité équitable

Chaque jour, pour chacun des 64 quartiers, à partir des cartes d'accès de 5.4 (recherche multi-sources) et des lignes :
- **Emplois accessibles en 30 minutes** : à pied et en bus (ménages sans voiture) ; en voiture (ménages motorisés).
- **Services accessibles** : école, clinique, commerce alimentaire, en 15 minutes à pied ou en bus.
- **Personnes âgées** (65 ans et plus) : vitesse de marche 1,0 m/s, marche ≤ 4 cases jusqu'à un arrêt [PI].
- **Mobilité réduite** (nouveau drapeau de personne) : 3 % des adultes et 15 % des 75 ans et plus [PI] ; deux-roues indisponible, marche jusqu'à l'arrêt ≤ 3 cases.

Indicateur : **écart d'accès** = accès moyen des ménages motorisés − accès moyen des ménages sans voiture, par quartier.

### C.9 Émissions et accidents

- **Émissions** : chaque jour, les véhicules-kilomètres par quartier (copie du trafic) donnent une émission `0,15 × véh-km voiture + 0,6 × véh-km bus ou camion` [PI], tamponnée dans le calque pollution n° 0 sur les routes du quartier. La diffusion et les effets relèvent de 5.7.
- **Accidents** : probabilité par heure simulée proportionnelle aux véhicules-kilomètres et à la congestion du quartier [PI]. Le lieu est tiré dans la **copie** (corrige A9), plus dans `sim._v_seg`.

---

## D. Données nécessaires

| Donnée | Valeur | Source |
|---|---|---|
| Vitesses marche, deux-roues | 1,3 et 4,5 m/s | [PI], ordres de grandeur courants |
| Facteur d'échelle des distances | × 8 | existant (`citizens.gd:786`) |
| Coût voiture | 0,25 € par km ; 180 € par mois et par voiture | [PI] ; 180 € repris de 5.2 |
| Tarif bus | 1,50 € ; abonnement plafonné à 40 € | [PI] ; 40 € repris de 5.2 |
| Taxi | 2 € + 1,5 € par km | [PI] |
| θ du logit | 0,15 | [PI] |
| Valeur du temps | 0,5 × revenu horaire par UC | [PI] |
| Possession de voiture | formule C.2 | [PI] |
| Mobilité réduite | 3 % et 15 % | [PI] |
| Lot de livraison | 10 unités ; seuil 3 jours de ventes | [PI] |
| Émissions | 0,15 et 0,6 par véh-km | [PI], unités de jeu |

Aucune source externe n'est citée dans cette phase.

---

## E. Structures et identifiants

| Structure | Clé | Champs | Sauvegardé |
|---|---|---|---|
| Ménage | `hid` (5.1) | + `cars` (0–2) | oui |
| Personne | `pid` (5.1) | + `mode` habituel (uint8), `pmr` (bool) | oui |
| Ligne de bus | index de ligne (existant) | + `buses` (réglé), `fare` | oui |
| Statistiques de ligne | ligne | montées, abandons, ponctualité, charge maximale | jour courant oui |
| Copie du trafic (P4) | segment, quartier | vitesses, véhicules, véh-km, cellules bloquées | non (recalculée) |
| Commande de livraison (nouveau) | `oid` (registre) | commerce, source, lot, échéance, état | oui |
| Accessibilité | quartier | emplois et services accessibles par profil | non (recalculée) |

---

## F. Algorithmes et calculs

**Ordre dans l'horloge (P4).**
- 20 économie : stocks, commandes de livraison.
- 30 ménages (mois) : possession de voiture ; budget transport selon le mode habituel.
- 45 services : cartes d'accès (5.4).
- 55 (nouveau) mobilité : congestion par quartier depuis la copie, accessibilité, réévaluation des modes habituels signalés, bilans de lignes.
- 60 événements : `RoadCongestionChanged`, `TransitOverloaded`.
- Heure simulée (hors horloge quotidienne, dans `citizens._process` comme aujourd'hui) : génération des trajets et choix ponctuels.

**Coût d'un choix.** Le coût généralisé utilise des durées en cache par (origine, destination, version du réseau, jour) : 5 modes × une recherche en table, aucun calcul de chemin supplémentaire par trajet. Les durées en bus sont mises en cache dans `link` (`_link_cache`, existant), avec l'intervalle du jour.

**Correspondance.** Pour chaque paire de lignes, les arrêts proches (≤ 2 cases) sont précalculés à `fleet.rebuild` ; `link` essaie les lignes directes puis ces paires.

---

## G. Fonctions existantes à modifier

| Fonction | Lieu | Changement |
|---|---|---|
| Énumération des motifs | `citizens.gd:36` | + `P_HEALTH`, `P_ADMIN` en fin |
| `_pick_mode` | `citizens.gd:412` | Coût généralisé et logit sur les modes disponibles (C.3, C.4) ; mode habituel |
| `_step_agent` | `citizens.gd:655` (départs l. 663-671, sorties l. 673-683) | Nouveaux motifs ; horaires selon les heures d'ouverture |
| `_minutes`, `_minutes_to` | `citizens.gd:786, 796` | Durée par mode et par quartiers traversés |
| `_emit` | `citizens.gd:882` | Correspondances (deux montées) ; passager voiture |
| Vitesse du trafic | `citizens.gd:590` | Conservée en secours ; congestion par quartier |
| `_refresh_cmin` | `citizens.gd:1008` | Cache par mode |
| `link`, `add_passenger` | `fleet.gd:509, 558` | Correspondance ; durée et coût de la liaison |
| Nombre de bus | `fleet.gd:225` (dans `rebuild`, l. 166) | Réglage par ligne |
| `_expire_waiting`, `on_day` | `fleet.gd:599, 644` | Ponctualité, charge maximale |
| `_spawn_truck` | `fleet.gd:341` | Camion d'une commande réelle |
| Fin de tâche du trafic | `city_sim.gd` (`_tick_task`, l. 314) | Publication de la copie (P4) avec vitesses et véh-km par quartier |
| `_new_accident` | `dispatch.gd:215` | Lit la copie (A9) |
| Cible de véhicules | `city_life.gd:875` | Trajets en voiture réels |
| Bruit routier | `city_life.gd:952, 954` | Selon le trafic ; émissions d'air (C.9) |

---

## H. Nouveaux fichiers

| Fichier | Rôle | Écrit |
|---|---|---|
| `mobility.gd` | Possession de voiture, coût généralisé, modes habituels, congestion par quartier, accessibilité, indicateurs | `cars`, `mode`, congestion, accessibilité |
| `logistics.gd` | Commandes et livraisons, retards | commandes |

`citizens.gd` garde la génération des trajets et l'émission ; `city_sim.gd`, `fleet.gd` et `peds.gd` gardent la simulation physique. C'est la séparation demandée par le cahier §6.

---

## I. Interactions avec les autres systèmes

| Dimension | Sens | Contenu |
|---|---|---|
| Démographie (5.1) | ← | Âges, statuts, mobilité réduite ; agents visibles |
| Économie (5.2) | ↔ | Durée de trajet dans le recrutement ; budget transport ; stocks → livraisons ; ruptures → ventes |
| Logement (5.3) | ↔ | Accessibilité dans la qualité du logement et la recherche ; voiture vendue en précarité |
| Services (5.4) | ↔ | Trajets école et santé ; conducteurs du dépôt ; secours retardés par la congestion et les incidents |
| Vie sociale (5.6) | → | Temps de trajet, surcharge, accessibilité → satisfaction et isolement |
| Environnement (5.7) | → | Émissions et bruit du trafic |
| Gouvernance (5.8) | ↔ | Tarifs, fréquences, lignes, voies ; budget transport |

---

## J. Événements déclencheurs

Format P4 : `kind/day/src/ids/vals/cause/text`.

| Événement (cahier §6) | Émis par | Quand |
|---|---|---|
| `TripGenerated` | citizens | Agrégé par heure, motif et mode (pas un événement par trajet) |
| `TripDelayed` | mobility | Durée réelle > 1,5 × durée prévue pour plus de 10 % des trajets d'un quartier dans l'heure [PI] |
| `TransitOverloaded` | fleet | Charge > 100 % sur une ligne pendant 2 heures ; levé à la fin |
| `RoadCongestionChanged` | mobility | `congestion_q` franchit 0,3 ou 0,6 [PI] (dans les deux sens) |
| `DeliveryFailed` | logistics | Livraison en échec ou très en retard |
| `NetworkChanged` | routes | `routes.version` change (route, sens unique, rond-point, ligne) |
| `CarOwnershipChanged` (nouveau) | mobility | Achat ou vente de voiture (agrégé par mois) |

---

## K. Conséquences immédiates et différées

| Cause | Immédiat | Différé |
|---|---|---|
| Nouvelle ligne de bus | Coût généralisé en baisse sur les paires desservies | Report modal, moins de voitures, moins de congestion et d'émissions ; valeur foncière (5.3) |
| Tarif augmenté | Recettes en hausse | Report vers la voiture ; budget des ménages modestes |
| Congestion | Trajets plus longs | Recrutement plus difficile (5.2), secours en retard (5.4), insatisfaction (5.6) |
| Accident | Rue bloquée | Détours, livraisons et secours en retard |
| Revenus en baisse | Voitures vendues | Plus de bus et de marche ; accès aux emplois réduit pour certains quartiers |
| Rupture de livraison | Rayon vide | Ventes perdues, puis éventuelle fermeture (5.2) |

---

## L. Sauvegardes et migrations

- **v11** ajoute : `cars` par ménage, `mode` et `pmr` par personne, `buses` et `fare` par ligne, commandes de livraison, statistiques de ligne du jour.
- **Migration v10 → v11** :
  - `cars` tiré par la formule C.2 avec la graine de la partie ; les agents dont le `_mode` sauvegardé est CAR rendent la possession obligatoire pour leur ménage (cohérence avec l'état chargé).
  - `mode` habituel = `_mode` actuel de l'agent s'il est disponible, sinon recalculé.
  - `buses` par ligne = nombre donné par l'ancienne formule (`fleet.gd:225`) : même service au chargement.
  - `fare` = 1,50 € ; les anciennes villes encaissent donc une recette nouvelle : un message l'annonce au premier chargement et propose la gratuité.
  - `pmr` tiré selon C.8.
- Les tableaux `_trips[motif][mode]` gagnent deux lignes de motif ; les anciennes sauvegardes (5 lignes) sont complétées par des zéros.

---

## M. Interfaces et indicateurs

- **Onglet Mobilité** (Gestion, existant) : temps domicile-travail moyen et médian ; part modale par motif ; fréquentation et surcharge par ligne ; ponctualité ; congestion par quartier ; livraisons à l'heure ; accidents ; émissions du trafic.
- **Fiche de ligne** : bus (réglage), intervalle, tarif, montées, abandons, charge maximale, retard moyen.
- **Accessibilité** : couche de carte « emplois accessibles en 30 min » par profil (motorisé, sans voiture, âgé, mobilité réduite) et écart d'accès.
- **Fiche de logement** : voitures du ménage, mode habituel de chaque membre, temps de trajet.

---

## N. Tests et critères d'acceptation

**Tests proposés, aucun exécuté dans cette phase.**

| ID | Objet | Critère |
|---|---|---|
| T-MOB-01 | Cahier §6 : les emplois génèrent des trajets | +100 postes pourvus → trajets « travail » +100 ± 5 % le jour ouvré suivant |
| T-MOB-02 | Cahier §6 : une ligne réduit certains coûts | Ligne créée entre A et B → coût généralisé moyen A→B en baisse pour les ménages sans voiture |
| T-MOB-03 | Cahier §6 : choix modaux → congestion | Tarif gratuit et 8 bus par ligne → part voiture en baisse et vitesse moyenne en hausse sur 5 jours |
| T-MOB-04 | Cahier §6 : un incident retarde | Accident sur une rue unique → secours, livraisons et trajets de la zone plus longs ; retour à la normale après dégagement |
| T-MOB-05 | Mode indisponible jamais choisi | 10 000 choix : aucun « voiture » sans voiture libre, aucun « bus » sans liaison, aucun deux-roues sous 11 ans |
| T-MOB-06 | Possession de voiture | Revenu par UC doublé → part des ménages motorisés en hausse |
| T-MOB-07 | Mode habituel stable | Sans événement, < 5 % des modes habituels changent d'un mois à l'autre |
| T-MOB-08 | Correspondance | A et B reliés seulement par deux lignes → liaison trouvée avec une correspondance |
| T-MOB-09 | Ponctualité | Ligne surchargée et congestion → part à l'heure en baisse |
| T-MOB-10 | Logistique | Industrie supprimée → importations en hausse ; route coupée → `DeliveryFailed` et rupture |
| T-MOB-11 | Accessibilité | Ligne de bus ajoutée dans un quartier sans voiture → écart d'accès réduit |
| T-MOB-12 | A9 corrigé | `_new_accident` ne lit plus `sim._v_on` ni `sim._v_seg` (contrôle du code) ; 1 000 accidents générés sans erreur |
| T-MOB-13 | Coût de calcul | Choix modal ≤ 0,05 ms par trajet ; étape « mobilité » de l'horloge ≤ 3 ms (machine de test, à refaire sur le PC du propriétaire) |
| T-MOB-14 | Migration v10 → v11 | Emplacement 3 chargé ; même nombre de bus par ligne ; part modale du premier jour à ± 10 points de la révision 17 |
| T-MOB-15 | Non-régression | `test_phase3`, `test_phase3b`, `test_input` passent |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Report modal brutal | Bus saturés, abandons en masse | Mode habituel réévalué au mois ; pénalité de surcharge dans le coût |
| Changement de part modale des anciennes villes | Congestion et recettes différentes au chargement | Calibrage de θ et des confort pour retrouver environ 60 % de voiture au-delà de 8 minutes (valeur actuelle de `_pick_mode`) ; T-MOB-14 |
| Congestion par quartier trop grossière | Embouteillage local mal rendu | 64 quartiers de 8 × 8 cases ; option de passer au segment plus tard (P5.5-D4 option B) |
| Coût de la copie du trafic | Temps de la tâche de fond | Copie limitée aux agrégats par quartier et aux cellules bloquées (7.2) |
| Échelle des recettes de bus | Recettes énormes ou nulles | Facteur `ECHELLE_SOCIALE` de 5.4 |
| Livraisons invisibles au-delà de 30 camions | Lien moins lisible | Indicateur « livraisons à l'heure » et alertes de rupture |

**Limites.** Aucun calcul n'a été exécuté dans cette phase. Les paramètres [PI] seront calibrés en phases 7 et 8. Les effets des émissions relèvent de 5.7, la satisfaction de 5.6, les politiques de transport de 5.8.

---

## P. Points de décision

**Décidé le 10 décembre 2026 : recommandations retenues pour P5.5-D1 à P5.5-D5.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P5.5-D1** | Choix modal | A : coût généralisé et logit, mode habituel pour travail et école ; B : mode le moins coûteux, sans aléa | **A** : réaliste (des gens différents font des choix différents) et stable grâce au mode habituel |
| **P5.5-D2** | Voiture du ménage | A : champ `cars` (0–2) par ménage, coût par voiture ; B : tout adulte peut conduire | **A** : demandé par le cahier (« un mode indisponible n'est jamais choisi ») et par l'accessibilité équitable |
| **P5.5-D3** | Bus | A : nombre de bus par ligne et tarif réglés par le joueur, correspondance ; B : formule automatique actuelle, gratuité | **A** : donne au joueur les leviers du cahier (fréquence, tarif) |
| **P5.5-D4** | Congestion dans les temps de trajet | A : facteur par quartier tiré de la copie du trafic ; B : vitesses par segment et chemins pondérés | **A** : peu coûteux et suffisant ; B reste possible plus tard |
| **P5.5-D5** | Logistique | A : livraisons reliées aux stocks, camion = lot ; B : camions visuels seulement | **A** : demandé par le cahier (« les retards affectent les stocks ») |
