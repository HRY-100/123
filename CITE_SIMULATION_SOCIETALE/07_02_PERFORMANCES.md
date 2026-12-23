# CITÉ — Phase 7.2 : performances

Rédigé le 10 décembre 2026. Base : révision 17, mesures de `test_audit` relevées pendant la phase 2 (journal `logs_p2/test_audit.log`), architecture validée (phase 4, §10), cibles de coût fixées par les dimensions 5.1 à 5.8, matrice d'interactions (phase 6), modèle de temps du 10 décembre.

Notation : `fichier.gd:ligne` = vérifié dans la révision 17 ; MESURÉ = relevé dans un journal ou un fichier réel ; DÉDUIT = calculé à partir de mesures ; [PI] = estimation ou cible à confirmer par la mesure ; [DÉC] = point de décision (§13).

**Aucun test n'a été exécuté pour cette phase.** Les mesures citées viennent des exécutions de la phase 2, sur la machine de travail : 4 cœurs, **sans carte graphique**. Elles ne valent pas pour le PC du propriétaire (i5-9300H, GTX 1050 Ti). Le §12 décrit les mesures à y faire.

---

## 1. Mesures disponibles

### 1.1 Simulation (`test_audit`, révision 17, ville de test)

Ville mesurée : 1 392 bâtiments, 9 042 logements, 7 082 emplois, 9 034 agents, 5 522 actifs tous employés. MESURÉ.

| Calcul | Coût | Cadence | Source |
|---|---|---|---|
| Agents (`citizens`), 1/8 des agents par image | 0,52 ms | chaque image | `citizens.gd:31, 637-642` |
| Effets de la ville, 8 étapes (une par image, une fois par seconde) | 1,7 / 2,4 / 1,8 / 3,9 / **4,1** / 2,1 / 3,1 / 1,8 ms (20,9 ms au total) | 8 images par seconde de jeu | `game_scene.gd:235-243`, `city_data.gd:643` |
| `_compute_stats` | 2,2 ms | au fil de la boucle | `game_scene.gd:225` |
| `_end_of_day` | **12,5 ms** | une fois par jour ; `economy.on_day` est déjà reporté à l'image suivante | `city_life.gd:191-202` |
| `_end_of_month` | 3,6 ms | une fois par mois | `city_life.gd:215` |
| Gestion `_refresh` | **26,0 ms** | quand l'empreinte de la ville change, onglet ouvert | `gestion.gd:168-175, 242` |
| Véhicules simulés | 169 | fil séparé | `city_sim.gd:309` |
| Mémoire statique | 204 Mo | — | — |
| Nœuds de la scène | 2 736 | — | — |

### 1.2 Rendu

- Dernière mesure sur la GTX 1050 Ti : environ 34 ms GPU par image, **avant** les révisions 10 à 16 (audit, risque R4).
- Elle n'a pas été refaite depuis. C'est un point en attente sur le PC du propriétaire.

### 1.3 Sauvegardes

`ville_8.json` : 454 Ko pour 1 391 bâtiments et 4 213 agents. MESURÉ (`07_01`, §1). Le temps d'écriture et de lecture n'a jamais été mesuré.

### 1.4 Outils déjà en place

- `_prof_add(nom, durée)` est déjà appelé pour : ville, reconstruction, interface (`game_scene.gd:226, 267, 272`), habitants et ménages (`citizens.gd:523, 549`), entreprises (`economy.gd:224`), secours (`dispatch.gd:100`), bus et camions (`fleet.gd:383`), piétons (`peds.gd:188`), météo (`weather.gd:68`).
- Autres outils : `perf_logger.gd` (CSV dans `user://bench`), `sim_benchmark.gd`, `diagnostics.gd` (endurance).
- Les nouveaux systèmes s'inscrivent dans `_prof_add` sous leur nom d'étape d'horloge. Aucun nouvel outil n'est nécessaire.

---

## 2. Volumes à supporter

| Grandeur | Révision 17 | Cible v11 | Source du plafond |
|---|---|---|---|
| Habitants | ≈ 9 000 à 25 000 (au-delà de 10 000 : groupes par immeuble) | jusqu'à 25 000 enregistrements (personnes + ménages pondérés) [PI] | `INDIV_MAX` 10 000 (`citizens.gd:28`) ; T-DEM-13 |
| Agents individuels | ≤ 10 000 | ≤ 10 000, inchangé | idem |
| Ménages pondérés | — (groupes non sauvegardés) | quelques centaines à quelques milliers | 5.1 |
| Entreprises | une par local d'emploi | ≤ 2 000 | 5.2 E |
| Bâtiments | ≈ 1 400 sur la ville de test | ≤ 4 096 lots (carte 64 × 64) | `N` = 64 |
| Institutions | — | ≤ 200 [PI] | 5.4 |
| Quartiers | 64 (8 × 8 cases) | 64 | `Q_SIZE` (`city_data.gd:529`) |
| Véhicules simulés | 169 mesurés | ≤ 6 000 | `city_life.gd:875` |
| Déplacements | ≈ 2 à 4 par agent et par jour [PI] | 20 000 à 40 000 choix de mode par jour | 5.5 |
| Liens sociaux | — | ≤ 6 × 10 000 = 60 000 | P5.6-D1 |
| Groupes × quartiers d'opinion | — | 7 × 64 = 448 cellules | 5.8 |

---

## 3. Trois niveaux de calcul

### 3.1 Individuel (personnes, ménages, entreprises)

| Calcul | Cadence | Coût prévu | Cible fixée |
|---|---|---|---|
| Activités et trajets des agents | chaque image, 1/8 des agents | 0,52 ms mesuré, + choix de mode | — |
| Choix de mode (logit, mode habituel) | à chaque départ de trajet | ≤ 0,05 ms par trajet ; à × 8, environ 36 trajets par image à 10 000 agents (DÉDUIT : 32 000 trajets ÷ 900 images par jour), soit ≤ 1,8 ms par image | T-MOB-13 |
| Démographie (naissance, vieillissement, décès, départs) | jour | ≤ 2 ms | T-DEM-13 |
| Emploi et entreprises | jour | ≤ 3 ms | T-ECO-15 |
| Logement (loyers, états, déménagements) | jour | ≤ 2 ms | 5.3 |
| Santé, files de consultation, aides | jour | ≤ 2 ms [PI] | 5.4 |
| Liens et satisfaction (7 dimensions) | jour, en lots | ≤ 4 ms | T-SOC-12 |

### 3.2 Par quartier (64 quartiers)

| Calcul | Cadence | Coût prévu |
|---|---|---|
| Chômage du quartier | aujourd'hui dans les effets (`_fx_quarter_unemp`, `city_life.gd:1191`) ; en v11, le lendemain d'un licenciement (P6-D2) | < 0,5 ms (une boucle sur les bâtiments) [PI] |
| Congestion du quartier | jour, depuis l'instantané de trafic | < 0,2 ms |
| Plaintes et tensions | jour | < 0,5 ms |
| Opinion (7 groupes × 64 quartiers) | jour, avec lissage | < 0,2 ms |
| Air et bruit (grille 64 × 64, regroupée par quartier pour l'affichage) | heure simulée | ≤ 2 ms par passe (T-ENV-13), soit 24 passes par jour ; à × 8, une passe toutes les 0,6 s |
| Carte d'accès aux services (distance sur le réseau) | quand le réseau ou un service change | < 2 ms (T-SER-07) |

### 3.3 Agrégé (ville)

| Calcul | Cadence | Coût prévu |
|---|---|---|
| Indicateurs et historique | jour | inclus dans `_compute_stats` (2,2 ms mesuré) |
| Grand livre, clôture du mois, tranches d'investissement | mois | ≤ 5 ms au total avec `_end_of_month` (3,6 ms mesuré) [PI] |
| Élections (dépouillement par quartier) | une fois par mandat | < 50 ms, un seul jour tous les 18 jours de jeu [PI] |
| Climat | jour | négligeable |

---

## 4. Budget de la journée : risque identifié

### 4.1 Somme des cibles

Étapes quotidiennes de l'horloge (ordre de la phase 6, §2) :

| Étape | Cible |
|---|---|
| Part conservée de l'actuel `_end_of_day` (flux, événements) | ≈ 5 ms [PI] (sur les 12,5 ms mesurées, une partie migre vers les étapes ci-dessous) |
| Démographie | 2 ms |
| Économie et recrutement | 3 ms |
| Logement | 2 ms |
| Services | 2 ms |
| Mobilité | 3 ms |
| Social | 4 ms |
| Indicateurs, environnement (part quotidienne), gouvernance | 2 ms |
| **Total** | **≈ 23 ms** |

L'architecture (§10) fixe « jour ≤ 15 ms, réparti sur 2 images au plus ». **La somme des cibles des dimensions dépasse ce plafond** : c'est le principal risque de performance de la v11. Sur la machine de test, l'actuel `_end_of_day` (12,5 ms) seul approche déjà le plafond.

### 4.2 Proposition [DÉC P7-D5]

L'horloge (`sim_clock.gd`) exécute les étapes du jour **dans leur ordre de priorité, réparties sur plusieurs images consécutives**, avec un budget de 6 ms par image [PI] :
- une étape n'est jamais coupée en deux ;
- l'ordre est inchangé, donc la règle de livraison P6-D2 et le déterminisme sont conservés ;
- toutes les étapes du jour lisent l'état arrêté au début du jour (instantané de trafic, date) ;
- en pratique, 4 à 5 images, soit moins de 0,1 s : invisible pour le joueur, y compris à × 8 où un jour dure 15 s.

`economy.on_day` est déjà reporté à l'image suivante aujourd'hui (`_eco_due`, `city_life.gd:197-200`). La proposition généralise ce mécanisme existant.

### 4.3 Alternatives écartées

- **Tout dans une image** : à-coups de 20 à 30 ms visibles à 60 images par seconde.
- **Réduire les fonctionnalités** pour tenir 15 ms : contraire aux décisions de 5.1 à 5.8.
- **Fil séparé pour toute la journée** : trop risqué, car `_bld` et les tableaux d'agents sont lus et écrits par l'interface et le rendu (§10).

---

## 5. Calculs périodiques

| Cadence | Durée réelle à × 1 | À × 8 | Contenu |
|---|---|---|---|
| Image | 16,7 ms (60 images par seconde) | idem | agents par lots, véhicules, rendu |
| Seconde (effets) | 1 s | 1 s (cadence réelle, indépendante de la vitesse) | 8 étapes d'effets, une par image |
| Heure simulée | 5 s | 0,6 s | air et bruit |
| Jour | 120 s | 15 s | horloge, étapes 10 à 78 |
| Semaine | 14 min | 1 min 45 s | rapports hebdomadaires des missions (`_last_week`) |
| Mois (28 à 31 jours) | 56 à 62 min | 7 à 8 min | clôture, grand livre, impôts, sauvegarde automatique (P7-D2) |
| Année de vie | 6 min | 45 s | vieillissement (traité au jour, par anniversaire) |
| Mandat (6 années de vie) | 36 min | 4 min 30 s | élection |

**Point d'attention :** à × 8, les effets restent calculés une fois par seconde réelle (`_effects_acc += dt`, `game_scene.gd:234`), donc environ 15 fois par jour de jeu, contre 120 fois à × 1. Les valeurs lissées sur la journée (satisfaction, pollution affichée) sont donc moins fines à × 8, mais pas fausses. Aucun changement n'est proposé.

---

## 6. Mises à jour des quartiers

- Les 64 quartiers sont calculés à partir des bâtiments (`_quarter`, `city_life.gd:1178`). En v11, chaque système écrit son agrégat de quartier une fois dans son étape du jour, pas à chaque image.
- Les lectures (interface, fiches, vues) se font sur ces agrégats. Aucune boucle sur les agents n'est faite pour l'affichage.
- **Gestion `_refresh` (26 ms mesurés)** dépasse le budget d'une image. Ce coût existe déjà à la révision 17. Il augmentera avec les nouveaux onglets (opinion, budget en sections, politiques). Comme il ne se déclenche que lorsque l'empreinte de la ville change (`gestion.gd:168-171`), il reste ponctuel.
  - **Proposition** : n'actualiser que l'onglet visible, et au plus une fois par jour de jeu pour les onglets d'historique.
  - **Seuil d'action** : plus de 16 ms sur le PC du propriétaire.

---

## 7. Mémoire

DÉDUIT, à 10 000 agents :
- Personnes : environ 30 champs × 4 octets en tableaux compactés, plus 6 liens × 4 octets, soit environ 150 o par personne → **1,5 Mo**.
- Ménages, entreprises, institutions : < 1 Mo.
- Grilles d'environnement (air, sols, bruit de jour et de nuit) : 4 × 4 096 × 4 o = 64 Ko.
- Historiques bornés : Gestion 360 jours (`gestion.gd:6`), journal 60 lignes (`events.gd:37`), grand livre 24 mois par section [PI] : < 1 Mo.

**Total ajouté : moins de 5 Mo, face aux 204 Mo mesurés**, qui sont surtout le rendu. La mémoire n'est pas un risque. Aucune optimisation n'est proposée.

Seule règle : les nouveaux tableaux par personne sont des `Packed*Array`, comme ceux de `citizens` aujourd'hui, et non des dictionnaires (un dictionnaire par personne coûterait de 10 à 20 fois plus [PI]).

---

## 8. Sauvegardes

- Taille prévue : environ 2 Mo à 10 000 personnes (`07_01`, §6.3).
- **Coût d'écriture** : construction du dictionnaire, `JSON.stringify`, écriture, puis relecture de contrôle (écriture atomique, `07_01` §6.2). Il n'a jamais été mesuré. Estimation : de 100 à 400 ms sur le fil principal pour 2 Mo [PI].
  - Sauvegarde manuelle : acceptable, puisqu'elle est accompagnée d'un message. Le jeu peut se figer brièvement.
  - Sauvegarde automatique de fin de mois : un à-coup d'une fraction de seconde une fois par heure de jeu. Acceptable, à vérifier.
- **Seuil d'action** : plus de 500 ms sur le PC du propriétaire. Optimisations possibles, dans l'ordre :
  1. relecture de contrôle allégée (taille et empreinte, sans nouvelle analyse JSON) ;
  2. écriture du texte dans un fil séparé, à partir d'un dictionnaire déjà construit ;
  3. compression (`FileAccess.open_compressed`).
- **Vignette** : `get_viewport().get_texture().get_image()` (`game_scene.gd:735`) attend la carte graphique. C'est déjà le cas aujourd'hui. Elle reste après l'écriture du fichier, et elle est omise pendant une sauvegarde automatique fenêtre réduite.
- **Chargement** : analyse JSON, migration éventuelle, puis reconstruction (`_on_roads_changed`, `_compute_effects`, `_compute_stats`). Le chargement a déjà un écran d'attente quand la carte change (`_loading`, `game_scene.gd:871-876`) ; il est utilisé à chaque chargement v11 ou migration.

---

## 9. Jeu fenêtre réduite et rattrapage d'absence

### 9.1 Fenêtre réduite

Modèle validé : le jeu continue quand la fenêtre est réduite.

**Constat :** aucune gestion de la réduction ou de la perte de focus n'existe (aucune notification de fenêtre dans le projet). La limite d'images est réglable : 30, 60, 120 ou aucune (`game_ui.gd:879`). Avec « aucune », un jeu réduit peut occuper un cœur entier sans rien afficher. DÉDUIT. Le comportement exact de Godot 4.7 sous Windows (rendu sauté ou non quand la fenêtre est réduite) est à vérifier sur le PC du propriétaire.

**Proposition :**
- Fenêtre réduite : limite à 20 images par seconde [PI], rendu, piétons, grues et vignettes coupés.
- La simulation continue à la même vitesse de jeu : les agents utilisent déjà le temps écoulé de l'image (`citizens.gd:631`).
- Le trafic (fil séparé) passe en mode réduit : pas de rendu, pas d'instantané partiel. L'instantané quotidien reste produit.
- Au retour, la limite d'origine est rétablie.

**Risque à mesurer :** à 20 images par seconde, le pas du trafic grandit. Il faut vérifier que les indicateurs de congestion du jour restent à ± 10 % de ceux à 60 images par seconde (test T-PERF-07). Sinon, le trafic fait plusieurs sous-pas par image.

**Décision D-7 A du propriétaire (12 déc. 2026, I-01-11) :** la congestion du jour varie de 6 à 18 % d'une journée à l'autre sur la même ville ; comparée sur quelques journées, elle ne permet pas de juger à ± 10 %. T-PERF-07 juge donc le risque à sa source : même cadence du trafic (calculs par seconde) et même pas qu'à 60 images par seconde, à ± 1 %. La congestion moyenne est seulement notée (rapport I-01-11, §6 bis).

### 9.2 Rattrapage d'absence

Modèle validé : un jour de jeu par minute d'absence, au plus 30 jours, mode prudent, désactivable.

**Déroulement proposé :**
1. Au chargement, durée d'absence = `now − saved_unix` (`07_01`, §8), bornée entre 0 et 30 jours.
2. Écran d'attente « Votre ville a vécu pendant votre absence ».
3. Pour chaque jour : 24 passes horaires des agents (activités sans trajets dessinés ni véhicules), étapes du jour de l'horloge, clôture de mois si elle tombe, avec `catching_up` = vrai.
4. Pendant le rattrapage, le drapeau `catching_up` (manque M3) empêche la météo extrême, les crises, les dilemmes et les décisions qui attendent le joueur de démarrer. Les chaînes déjà commencées continuent.
5. À la fin : reconstruction du trafic, puis un résumé des 30 jours au plus (naissances, départs, fermetures, solde), tiré du journal.

**Coût DÉDUIT par jour rattrapé :**
- 24 passes d'agents × 4,1 ms (8 lots de 0,52 ms) ≈ 100 ms ;
- étapes du jour ≈ 23 ms ;
- effets ≈ 21 ms ;
- **total ≈ 145 ms par jour, soit environ 4,4 s pour 30 jours** sur la machine de test.
- **Cible : ≤ 10 s pour 30 jours** sur le PC du propriétaire [PI].
- Si la cible n'est pas tenue, les passes d'agents passent à 6 par jour au lieu de 24. Les résultats quotidiens (emploi, loyers, démographie) n'en dépendent pas, car ils sont calculés au jour.

---

## 10. Multithreading

**Existant :** seul le trafic tourne dans un fil séparé (`WorkerThreadPool.add_task`, `city_sim.gd:309`, avec attente l. 201 et 254-255). Son générateur aléatoire est propre au fil (`city_sim.gd:175`).

**Candidats examinés :**

| Calcul | Fil séparé ? | Raison |
|---|---|---|
| Air et bruit (grille 64 × 64) | **Possible, seulement si la mesure dépasse 2 ms par passe** | Entrées et sorties isolées : sources lues au début, champ écrit à la fin |
| Carte d'accès aux services | Possible, même condition (> 2 ms) | Lit le graphe routier, écrit une grille ; recalcul rare |
| Étapes du jour | Non | Lisent et écrivent `_bld` et les agents, partagés avec l'interface ; le gain ne justifie pas le risque d'accès concurrents |
| Sauvegarde (écriture du texte) | Possible (§8, option 2) | Après construction du dictionnaire sur le fil principal |
| Choix de mode | Non | ≤ 1,8 ms par image à × 8 (§3.1), réparti entre les lots d'agents |

**Règle :** un calcul ne passe dans un fil que si une mesure sur le PC du propriétaire montre un dépassement. Son résultat est alors appliqué à une étape d'horloge précise, pour garder le déterminisme. Aucune donnée n'est écrite par un fil pendant que le fil principal la lit.

---

## 11. Risques et optimisations proposées

Seuls les points où un problème ou un risque est identifié reçoivent une optimisation.

| N° | Risque | Constat | Proposition | Seuil d'action |
|---|---|---|---|---|
| PF1 | Journée trop lourde | 23 ms de cibles contre 15 ms de plafond (§4) | Étapes du jour réparties sur plusieurs images [DÉC P7-D5] | Toujours (structurel) |
| PF2 | Gestion lente | 26 ms mesurés (§6) | Actualiser seulement l'onglet visible | > 16 ms sur le PC du propriétaire |
| PF3 | Sauvegarde qui fige | Non mesuré ; 2 Mo prévus (§8) | Contrôle allégé, puis fil séparé, puis compression | > 500 ms |
| PF4 | Jeu réduit qui consomme | Aucune gestion de la réduction (§9.1) | Limite à 20 images par seconde, rendu coupé | Toujours (consommation sur portable) |
| PF5 | Rattrapage long | ≈ 4,4 s prévus pour 30 jours (§9.2) | 6 passes d'agents par jour au lieu de 24 | > 10 s |
| PF6 | Rendu sur la GTX 1050 Ti | 34 ms GPU avant les révisions 10 à 16, non remesuré (R4) | Hors périmètre de la simulation ; mesure préalable obligatoire (lot L0) | Mesure à faire |
| PF7 | Air et bruit | 2 ms par passe × 24 passes par jour | Fil séparé (§10) | > 2 ms par passe |

**Pas de risque identifié, donc pas d'optimisation :** mémoire (§7), quartiers (§6, hors Gestion), choix de mode, opinion, élections.

---

## 12. Protocole de mesure

### 12.1 Sur la machine de travail (sans carte graphique)

- `test_audit` étendu : chaque étape d'horloge mesurée par `_prof_add`, sur la ville de test (9 034 agents) et sur une ville poussée à 10 000 agents et 15 000 habitants en ménages pondérés.
- 360 jours à × 8 sans intervention : maximum et 99e centile du temps par image, temps de chaque jour, de chaque mois et de la sauvegarde automatique.
- Sauvegarde et chargement d'un fichier de 2 Mo : durée de chaque phase (dictionnaire, texte, écriture, relecture, renommage).

Note : les exécutions longues ont déjà été interrompues sur cette machine. Les mesures sont donc découpées en séquences de 10 minutes au plus, avec un journal écrit au fil de l'eau.

### 12.2 Sur le PC du propriétaire (i5-9300H, GTX 1050 Ti)

- Mêmes séquences, dans le jeu exporté pour Windows, avec `perf_logger` (CSV dans `user://bench`).
- En plus : temps GPU par image (risque R4), fenêtre réduite pendant 10 minutes (charge du processeur dans le gestionnaire des tâches), rattrapage de 30 jours.
- Les résultats remplacent les valeurs [PI] de ce document et décident des seuils d'action du §11.

---

### 12.3 Premières mesures sur le PC du propriétaire (10 déc. 2026, I-00-02)

Résumé, détail dans `rapports/I-00-02_RAPPORT.md` : la carte graphique limite dans tous les essais (48 à 98 ms de GPU par image contre 2 à 4 ms de rendu côté processeur, jusqu'à 28 000 habitants) ; démarrage en 7,6 à 8,8 s ; mémoire 192 à 234 Mo. La qualité automatique du jeu était active pendant ces essais : **aucune valeur ne remplace encore les [PI]**. Série à qualité fixe annoncée par le propriétaire, fichiers non reçus.

## 13. Tests proposés (aucun exécuté)

| ID | Objet | Critère |
|---|---|---|
| T-PERF-01 | Budget par image | 99e centile ≤ 16,7 ms (hors rendu) sur 360 jours à × 8, PC du propriétaire |
| T-PERF-02 | Journée répartie | Aucune image avec plus de 6 ms d'étapes d'horloge ; ordre des étapes identique à celui d'une journée en une image (même journal d'événements) |
| T-PERF-03 | Étapes | Chaque étape ≤ sa cible (T-DEM-13, T-ECO-15, T-MOB-13, T-SOC-12, T-ENV-13, T-SER-07) |
| T-PERF-04 | Mois | Clôture du mois ≤ 5 ms, hors sauvegarde automatique |
| T-PERF-05 | Sauvegarde | Écriture et contrôle d'un fichier de 2 Mo ≤ 500 ms ; chargement ≤ 3 s, hors terrain |
| T-PERF-06 | Rattrapage | 30 jours ≤ 10 s ; aucune canicule ni crise démarrée pendant le rattrapage |
| T-PERF-07 | Fenêtre réduite | Charge du processeur au moins 50 % plus basse qu'au premier plan [PI] ; congestion du jour à ± 10 % de celle mesurée à 60 images par seconde (décision D-7 A : jugé sur la cadence et le pas du trafic à ± 1 % ; congestion notée sans verdict) |
| T-PERF-08 | Gestion | `_refresh` de l'onglet visible ≤ 16 ms |
| T-PERF-09 | Mémoire | + 10 Mo au plus par rapport à la révision 17 sur la même ville |
| T-PERF-10 | Endurance | 10 parties de 360 jours sans croissance continue de la mémoire (`diagnostics.gd`, CSV d'endurance) |

---

## 14. Points de décision

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P7-D5** | Budget de la journée | A : étapes réparties sur plusieurs images, 6 ms par image, ordre conservé ; B : plafond de 15 ms en une ou deux images, en réduisant les calculs | **A** : garde toutes les fonctionnalités décidées, reste invisible (< 0,1 s) et déterministe |
| **P7-D6** | Fenêtre réduite | A : 20 images par seconde, rendu coupé, simulation à vitesse normale ; B : aucune adaptation | **A** : le jeu tourne réduit par décision ; sans adaptation, il peut occuper un cœur entier |

Les seuils d'action du §11 sont des propositions. Ils seront confirmés ou corrigés après les mesures sur le PC du propriétaire.

**Décidé le 10 décembre 2026 : P7-D5 A, P7-D6 A (recommandations retenues). Phase validée le 10 décembre 2026.**
