# CITÉ — Phase 3 : cartographie des dépendances

Rédigé le 9 décembre 2026. Base : archive de la révision 17 (`CITE-gestion-etat.zip`, SHA-256 `65006cbc…d9b1d`), dossier `bench/` (30 scripts, 22 371 lignes). Aucun fichier source modifié.

## 0. Méthode et fiabilité

- **Relevés automatiques** sur la copie d'audit (scripts Python lancés hors projet) :
  - références d'un module vers un autre (`game._citizens`, `g._fleet`…) ;
  - écritures d'un module enfant dans les données de `game` (`game._x = …`, `+=`, `-=`) ;
  - appels de méthodes de `game` depuis les modules ;
  - fonctions redéfinies le long de la chaîne d'héritage.
- **Lecture manuelle** des chemins signalés ; les numéros de ligne cités ont été relus.
- **Fiabilité :**
  - **VÉRIFIÉ** : constaté dans le code, ligne citée.
  - **DÉDUIT** : conclusion tirée de lignes vérifiées, sans essai d'exécution.
- **Limite du relevé :** une écriture faite à travers une variable locale (`var b = game._bld[id]` puis `b.bad += 1`) n'est pas captée par le relevé automatique. Celles qui touchent l'état des bâtiments ont été cherchées à la main (§5).

Les comptes du §2 sont des nombres d'occurrences dans le texte, pas des appels à l'exécution : ils mesurent le couplage du code, pas la fréquence d'usage.

---

## 1. Vue d'ensemble

```mermaid
flowchart TB
  subgraph GAME["Objet « game » (une seule instance, ~9 100 lignes)"]
    direction TB
    BS[bench_scene.gd<br/>rendu, ciel, caméra de banc] --> CD[city_data.gd<br/>constantes, grilles, données]
    CD --> CT[city_terrain.gd<br/>terrain, environnement]
    CT --> CB[city_build.gd<br/>construction, routes, zones]
    CB --> CL[city_life.gd<br/>statistiques, effets, jour, mois]
    CL --> GS[game_scene.gd<br/>démarrage, boucle, outils, sauvegarde]
  end

  GS -- crée --> SIM[city_sim<br/>trafic, tâche de fond]
  GS -- crée --> CIT[citizens + households<br/>agents, ménages]
  GS -- crée --> ECO[economy<br/>entreprises]
  GS -- crée --> DIS[dispatch<br/>secours]
  GS -- crée --> FLE[fleet<br/>bus, camions, secours visibles]
  GS -- crée --> EV[events<br/>journal structuré]
  GS -- crée --> ROU[routes<br/>itinéraires]
  GS -- crée --> PED[peds<br/>piétons]
  GS -- crée --> WEA[weather<br/>météo visuelle]
  GS -- crée --> UI[game_ui / gestion / missions<br/>diagnostics / ui_fx / tutorial / flanerie]

  CIT -. lit et écrit .-> GAME
  ECO -. lit et écrit .-> GAME
  DIS -. lit et écrit .-> GAME
  UI -. lit et écrit .-> GAME
  CL -- appelle chaque jour --> CIT & ECO & DIS & FLE & EV
```

Tous les modules reçoivent `game` dans `setup(self)` (`game_scene.gd:24-82`) et y accèdent librement. Il n'y a ni interface, ni signal utilisé, ni contrat de données. **VÉRIFIÉ.**

---

## 2. Modules centraux et secondaires

### 2.1 Classement

| Module | Rôle | Lignes | Modules qui le référencent | Modules qu'il référence | Classe |
|---|---|---|---|---|---|
| Chaîne `game` (bench_scene → game_scene) | Données, règles, boucle, sauvegarde, outils | 9 122 | tous | tous | **Central, noyau** |
| `citizens.gd` (+ `households.gd`) | Agents, ménages, revenus, loyers, trajets | 1 151 + 243 | 8 | 6 | **Central** |
| `city_sim.gd` | Trafic (tâche de fond) | 1 149 | 7 | 0 | **Central** |
| `fleet.gd` | Bus, camions, véhicules de secours visibles | 780 | 7 | 4 | **Central** |
| `events.gd` | Journal structuré, résumés | 184 | 4 | 1 | Central (pivot de messages) |
| `economy.gd` | Entreprises, faillites | 249 | 5 | 2 | Secondaire (règles) |
| `dispatch.gd` | Incidents et secours | 640 | 4 | 4 | Secondaire (règles) |
| `routes.gd` | Graphe d'itinéraires | 217 | 5 | 0 | Secondaire (service) |
| `peds.gd` | Piétons | 323 | 3 | 4 | Secondaire (présentation) |
| `weather.gd` | Météo visuelle | 95 | 4 | 0 | Secondaire (présentation) |
| `game_ui.gd`, `gestion.gd`, `missions.gd`, `diagnostics.gd`, `ui_fx.gd`, `tutorial.gd`, `flanerie.gd` | Interface | 6 029 | — | jusqu'à 9 | Secondaire (interface), **mais missions et diagnostics écrivent des règles** (§5) |

### 2.2 Références entre modules (nombre d'occurrences, relevé automatique)

| Depuis ↓ / vers → | sim | cit | fleet | disp | ev | eco | routes | peds | missions | ui | gestion |
|---|---|---|---|---|---|---|---|---|---|---|---|
| **city_life** | 19 | **34** | 6 | 5 | 11 | 8 | — | 1 | 4 | — | 2 |
| **game_scene** | 24 | 16 | 16 | 10 | 6 | 10 | 3 | 3 | 16 | 40 | 16 |
| city_build | — | 4 | 3 | — | — | — | 2 | — | — | — | — |
| citizens | 5 | — | 5 | — | 7 | 1 | 2 | 4 | — | — | — |
| dispatch | 4 | 2 | **13** | — | — | — | 1 | — | — | — | — |
| fleet | 5 | — | — | 2 | — | — | 4 | 5 | — | — | — |
| economy | — | 3 | — | — | 8 | — | — | — | — | — | — |
| events | — | — | — | — | — | — | — | — | 7 | — | — |
| peds | 1 | 4 | — | — | — | — | 2 | — | — | — | — |
| gestion | 7 | 9 | 9 | 2 | 12 | 4 | — | — | 4 | 3 | — |
| missions | 12 | — | — | — | — | — | — | — | — | 1 | — |
| diagnostics | 4 | 4 | 2 | — | — | — | — | 7 | — | 4 | — |

Lecture : `city_life` est le premier client de `citizens` (34 occurrences) ; `gestion` lit presque tous les modules de simulation ; `dispatch` dépend fortement de `fleet`.

---

## 3. Dépendances directes

### 3.1 Ordre d'exécution par image (`game_scene.gd:191-272`) — VÉRIFIÉ

```mermaid
sequenceDiagram
  participant GS as game_scene._process
  participant CL as city_life (hérité)
  participant ECO as economy
  participant CIT as citizens
  participant FLE as fleet
  participant DIS as dispatch
  participant EV as events
  participant SIM as city_sim (nœud enfant)
  GS->>GS: _frame_dt = dt, caméra
  GS->>CL: _spawn_one() × n (GROW_EVERY = 0,3 s simulées)
  GS->>CL: _advance_city(sim_dt) : chantiers, flux _residents, cible de véhicules
  GS->>CL: _compute_stats() toutes les 0,5 s RÉELLES
  GS->>CL: _effects_stage(k) : 8 étapes, une par image, cycle d'1 s RÉELLE
  Note over GS: changement de jour détecté
  GS->>ECO: on_day() (différé d'une image si _eco_due)
  GS->>CL: _end_of_day()
  CL->>CL: _monthly_events(1/30)
  CL->>CIT: on_day() revenus, loyers, déménagements
  CL->>FLE: on_day()
  CL->>DIS: on_day()
  CL->>EV: weekly_summary() (tous les 7 jours)
  GS->>CL: _end_of_month() → _month_update()
  GS->>GS: _rebuild_chunk (2 au plus), _sync_traffic, _update_ui
  Note over SIM,CIT: puis, dans l'ordre de l'arbre : city_sim._process,<br/>citizens._process, fleet, peds, weather, dispatch…<br/>qui lisent _frame_dt écrit plus haut
```

### 3.2 Appels des modules vers les méthodes de `game` — VÉRIFIÉ

| Module | Méthodes de `game` appelées (règles métier uniquement) |
|---|---|
| dispatch | `_log_event` (6), `_quarter` (3), `_fire_destroy` (2), `_hurt`, `_svc_lv`, `_budget_f`, `_mark_dirty_cell` |
| economy | `_business_tax`, `_degrade` |
| citizens | `_svc_lv`, `_budget_f` |
| fleet | `_budget_f`, `_cell_pos`, `_has_road` |
| missions | `_compute_stats`, `_count_kind`, `_reward` |
| diagnostics | `_place_service`, `_remove_building`, `_compute_effects`, `_on_roads_changed`, `_on_zones_changed` (outils de mesure) |
| gestion | `_change_tax`, `_change_budget`, `_take_loan`, `_set_tool`, `_set_service`, `_update_view` (commandes du joueur, légitimes) |

---

## 4. Dépendances circulaires — VÉRIFIÉ

| Cycle | Preuve | Nature | Gravité |
|---|---|---|---|
| **Tout module ↔ `game`** | `setup(self)` puis accès à `game._…` ; `game` appelle `on_day()` des modules | Structurel : aucun module n'est testable sans un `game` complet | Haute |
| **Chaîne d'héritage inversée** | `city_build.gd:2384-2404` déclare 5 fonctions vides (`_compute_effects`, `_pay`, `_sync_traffic`, `_undo_begin`, `_undo_keep_building`, `_undo_push`) redéfinies plus bas, dans `city_life.gd:869, 906` et `game_scene.gd:512-562` ; idem `_set_speed` (`city_life.gd:1665` → `game_scene.gd:1476`) | Un fichier « parent » dépend de comportements écrits dans ses « enfants » | Moyenne |
| `economy` ↔ `citizens` | `economy` lit les agents (3) ; `citizens` lit `economy` (1) | Données croisées emploi / entreprise | Moyenne |
| `economy` → `game._degrade` → `_evict` → `citizens` | `economy.gd:240`, `city_life.gd:176-189` | Faillite → dégradation → expulsion, par appels en chaîne | Moyenne |
| `fleet` ↔ `dispatch` | `dispatch` → `fleet` (13), `fleet` → `dispatch` (2) | Envoi des véhicules et retour d'arrivée | Faible (cohérent métier) |
| `citizens` ↔ `peds` | `citizens` → `peds` (4), `peds` → `citizens` (4) | Piétons issus des trajets | Faible |
| `game_ui` ↔ `diagnostics` | 11 et 4 occurrences ; `game_ui` remplace `game._diag` (`game_ui.gd:845, 848`) | Interface ↔ outil de mesure | Faible |

---

## 5. Accès directs aux données partagées

### 5.1 Écritures des modules enfants dans `game` — VÉRIFIÉ

| Donnée | Écrite par (fichier:ligne) | Remarque |
|---|---|---|
| `_money` | `game_scene`, `city_life` ; **`dispatch.gd:439`** (cambriolage) ; **`missions.gd:772`** (récompenses) ; `diagnostics.gd:360` (mesure) | 3 modules débitent ou créditent la caisse sans passer par `_pay` ; pas de journal comptable |
| `_mood` | `city_life.gd:232` (décroissance) ; **`missions.gd:656, 662, 775`** | Règle de moral portée par un module d'interface |
| `_tax`, `_demand_bonus` | **`missions.gd:784, 778`** | Effets de décisions écrits par l'interface |
| `_residents` | `city_life.gd:345` (flux) ; `city_build.gd:814` (expulsion) ; **`citizens.gd:359`** ; `game_scene.gd:149, 967` | 3 écrivains de la population agrégée (anomalie A1) |
| `_bld[id].bad` | `city_life.gd:178` (`_degrade`) ; `city_life.gd:289` (remise à 0) ; **`dispatch.gd:404`** | `dispatch` incrémente `bad` **sans passer par `_degrade`** : pas d'abandon à 3, pas de démolition à 6 (§7) |
| `_bld[id].hp` | `city_life.gd:702` (`_hurt`), `city_life.gd:727` (réparation) ; via `_hurt` depuis `dispatch` | Seul chemin propre ; à généraliser (D2) |
| `_bld[id].sat` | `city_life` (`_fx_sat`) ; **`dispatch.gd:442`** | Deux écrivains de la satisfaction |
| `_q_relief` | **`dispatch.gd:449, 544`** | Soulagement de la délinquance par quartier, écrit par le module de secours |
| `_env`, `_sun` | `weather.gd:87-89` ; `diagnostics.gd:193-247` | Présentation, sans effet sur la simulation (A7) |
| `_view`, `_view_button` | `gestion.gd:564-565` ; `tutorial.gd:170-171` | Interface, sans risque métier |

### 5.2 Données les plus partagées en lecture (nombre de modules lecteurs)

`_sim_speed` (10), `_bld` (9), `_road` (7), `_sim` (7), `_citizens` (6), `_frame_dt` (5), `_time` (5), `_fleet` (5), `_money` (5), `_pop` (5), puis `_crime`, `_vacancy`, `_land`, `_cov`, `_residents`, `_goods` (4 chacun).

`_bld` est un dictionnaire de dictionnaires sans schéma : 9 modules y lisent des clés (`kind`, `hp`, `bad`, `sat`, `ew`, `et`, `fire`…) sans contrat. Toute nouvelle clé ou tout renommage touche potentiellement 9 fichiers. **VÉRIFIÉ** (nombre de lecteurs) ; **DÉDUIT** (portée d'un renommage).

### 5.3 Données partagées entre fils d'exécution

- `city_sim` calcule dans une tâche de fond (`city_sim.gd:309`, `_tick_task`) et écrit `_v_seg`, `_v_pos`, `stat_*` (`city_sim.gd:430-445`).
- `dispatch._new_accident` lit `_v_on` et `_v_seg` depuis le fil principal (`dispatch.gd:219-221`) sans attendre la tâche : **A9, VÉRIFIÉ**.
- `missions`, `gestion` et `diagnostics` lisent `stat_stopped` et `stat_avg_speed` pendant que la tâche peut les écrire. Ce sont des nombres simples : **risque faible, DÉDUIT**.
- Les autres échanges passent par les tampons `_pending_*` (`city_sim.gd:45-127, 266-280`), appliqués quand la tâche est terminée : correct.

---

## 6. Responsabilités dupliquées — VÉRIFIÉ

| Responsabilité | Endroits | Conséquence |
|---|---|---|
| **Population** | `_residents` (flux agrégé, `city_life.gd:345`) ; agents (`citizens.count`) ; `_pop` (`city_life.gd:62`) | Trois chiffres à réconcilier (A1, COM-02) |
| **État physique d'un bâtiment** | `bad` (crans 0–6) et `hp` (0–100) | Deux échelles, deux règles de réparation : `bad` revient à 0 dès que la satisfaction dépasse 0,4 (`city_life.gd:285-289`) ; `hp` se répare de `REPAIR_PER_DAY` sous conditions (`city_life.gd:725-727`) (A3, D2) |
| **Dégradation** | `_degrade` (`city_life.gd:176`) ; `dispatch.gd:404` ; `_hurt` / effondrement (`city_life.gd:714-743`) ; `_fire_destroy` (`city_life.gd:746`) | Quatre chemins vers la ruine, aux effets différents |
| **Salaire** | `PROFILES[p].wage` reçu par le ménage (`households.gd:193`) ; `economy.WAGE` payé par l'entreprise (`economy.gd:26`) | Revenu et charge salariale découplés (ECO-10) |
| **Emploi** | `_jobs` compté par bâtiment (`city_life.gd:63`, avec `economy.activity`) ; affectation des agents (`citizens`) ; chômage = 1 − employés / adultes (`city_life.gd:83`) | Postes non individualisés (ECO-06) |
| **Mouvements de caisse** | `_pay` (`game_scene.gd:562`) ; écritures directes de `_money` dans 3 modules (§5.1) | Pas de grand livre ; aides non imputées (SER-10) |
| **Sans-abri** | `_homeless` agrégé (`city_life.gd:542`) ; ménages sans logement dans `citizens` | Deux notions sans lien (LOG-11) |
| **Synchronisation du trafic** | `_sync_traffic` vide (`city_build.gd:2392`) et réel (`city_life.gd:869`) | Redéfinition, pas une duplication de traitement |

---

## 7. Traitements redondants et incohérences de chemin

1. **Incendie endommageant.**
   - `dispatch.gd:404` ajoute un cran de `bad` sans appeler `_degrade`. Résultat : l'abandon à 3 (assombrissement et expulsion) et la démolition à 6 ne se déclenchent pas par ce chemin.
   - La ligne 407 ne restaure la couleur que si `bad < 3`.
   - **VÉRIFIÉ** (lecture) ; effet en jeu **DÉDUIT**, non essayé.
2. **Remise à zéro de `bad`.** Elle dépend de la satisfaction (`city_life.gd:285-289`), indépendamment de `hp`. Un bâtiment peut être « réparé » en `bad` tout en restant à 10 PV, ou l'inverse. **DÉDUIT.**
3. **Effets urbains et statistiques cadencés en temps réel.**
   - `_effects_acc += dt` (`game_scene.gd:234`) et `_stats_acc += dt` (`game_scene.gd:222`) utilisent `dt`, pas `sim_dt`.
   - À ×8, les couvertures, le moral et les statistiques sont recalculés 8 fois moins souvent par jour simulé.
   - **VÉRIFIÉ** (code), effet **DÉDUIT**.
4. **Comptes des entreprises.**
   - `economy.on_day()` est différé d'une image par `_eco_due` (`game_scene.gd:247-252`).
   - Il est aussi appelé directement depuis `_end_of_day` quand plusieurs jours passent dans la même image (`city_life.gd:197-200`).
   - Deux chemins d'appel pour le même calcul ; l'ordre par rapport à `citizens.on_day` change selon la vitesse. **VÉRIFIÉ.**
5. **`events.posted`** est émis (`events.gd:132`) sans aucun abonné : le journal est diffusé par appels directs (`events` → `missions`, 7 occurrences). **VÉRIFIÉ** (A6).
6. **`_fleet.lines.clear()` redondant** (`game_scene.gd:107`) : déjà signalé (A10).

---

## 8. Risques de désynchronisation

| ID | Risque | Origine | Fiabilité |
|---|---|---|---|
| DS-1 | Population affichée ≠ agents ≠ ménages | 3 écrivains de `_residents` (§5.1) | VÉRIFIÉ (écrivains), DÉDUIT (écart) |
| DS-2 | Bâtiment détruit ou abandonné alors que ses agents y habitent ou y travaillent encore pendant un jour | `_remove_building` et `_evict` appelés depuis 4 chemins ; mise à jour des agents par `citizens.on_day` | DÉDUIT |
| DS-3 | Ordre `economy.on_day` / `citizens.on_day` variable selon la vitesse | §7.4 | VÉRIFIÉ |
| DS-4 | Statistiques en retard sur la simulation à vitesse élevée | §7.3 | DÉDUIT |
| DS-5 | Lecture de l'état du trafic pendant son calcul | §5.3, A9 | VÉRIFIÉ |
| DS-6 | Identifiants réattribués au chargement : références stockées (incidents ouverts de `dispatch.open`, lieux de travail des agents) potentiellement décalées | `game_scene._load`, A13 | DÉDUIT (rechargement correct dans test_menages, mais non couvert pour tous les cas) |
| DS-7 | Caisse modifiée hors `_pay` : bilans mensuels incomplets | §5.1 | VÉRIFIÉ |

---

## 9. Risques de régression

| ID | Changement futur | Fichiers exposés | Filet actuel |
|---|---|---|---|
| RG-1 | Source unique de population (D3) | city_life, city_build, citizens, households, game_scene (save/load), missions, gestion, dispatch | test_menages (20), test_phase2 (18), test_compat |
| RG-2 | Fusion `bad` → `hp` + statut d'occupation (D2) | city_life (4 endroits), dispatch, economy, game_scene (save/load : `game_scene.gd:771, 920`), city_build (rendu façade) | test_etat (11), test_phase45 (29) ; **aucun test sur l'abandon à 3 ni la démolition à 6** |
| RG-3 | Identifiants persistants | game_scene._load, citizens, households, dispatch.open, economy | test_menages (rechargement), test_etat |
| RG-4 | Schéma de `_bld` (clés typées) | 9 modules lecteurs | aucun test de schéma |
| RG-5 | Temps simulé unique (heure, jour, mois) | game_scene._process, city_life, tous les `on_day` | test_run (partie complète) |
| RG-6 | Grand livre comptable | game_scene, city_life, dispatch, missions, economy, citizens | aucun test de bilan |
| RG-7 | Séparer les règles de l'interface (missions, diagnostics) | missions, game_ui, gestion | test_ui (boutons 261 / 261), captures non vérifiées |

---

## 10. Points de couplage critiques

Classés par effet sur les travaux P0 de la phase 2.

1. **`_bld` (dictionnaire sans schéma), lu par 9 modules.** C'est le cœur de toutes les dimensions (logement, emploi, secours, économie).
2. **Population à trois sources** : `_residents`, agents et `_pop`.
3. **État des bâtiments à deux échelles et quatre chemins de dégradation** : `bad`, `hp`, `_degrade`, `dispatch.gd:404`, `_hurt`, `_fire_destroy`.
4. **Caisse sans point d'entrée unique** : `_money` est écrit par 3 modules en plus de `_pay`.
5. **`_end_of_day` comme orchestrateur implicite** (`city_life.gd:191-213`). Le chemin de `economy.on_day` est double.
6. **Chaîne d'héritage de 9 122 lignes**, avec des fonctions vides redéfinies plus bas : tout est dans `game`, et rien n'est isolable.
7. **Accès au trafic depuis le fil principal** (A9).

---

## 11. Consolider avant de créer

### 11.1 À consolider d'abord (aucun nouveau module avant cela)

| Ordre | Consolidation | Pourquoi d'abord | Exigences débloquées (phase 2) |
|---|---|---|---|
| C1 | **Identifiants stables** pour bâtiments, ménages et agents, sauvegardés | Toute relation (logement, poste, incident) en dépend | COM-01, DEM-01, ECO-06, LOG-01 |
| C2 | **Un seul point d'écriture pour l'état des bâtiments** : `hp` + statut d'occupation (D2) ; `dispatch.gd:404` et les remises à zéro de `bad` passent par lui | Supprime 4 chemins incohérents | LOG-05, LOG-07, COM-02 |
| C3 | **Une seule source de population** : les ménages (D3) ; `_residents` et `_pop` deviennent calculés | Préalable au cycle de vie | COM-02, DEM-10, DEM-11, DEM-14 |
| C4 | **Un seul point d'entrée pour la caisse** : `_pay` étendu à une écriture par catégorie | Bilans fiables, aides imputées | SER-10, ECO-10, GOV-* |
| C5 | **Un ordre quotidien explicite et unique** : un seul appel de `economy.on_day`, ordre fixe entre modules ; cadence des effets en temps simulé | Résultats indépendants de la vitesse | COM-03, DS-3, DS-4 |
| C6 | **Accès au trafic sans concurrence** : `dispatch` lit une copie publiée par `city_sim` | Supprime A9 | MOB-* (secours) |
| C7 | **Règles sorties de l'interface** : effets des décisions de `missions.gd:772-784` confiés à un module de règles | Interface sans effet de bord sur la simulation | GOV-* |

### 11.2 Nouveaux modules envisagés (une responsabilité chacun ; conception détaillée en phase 4)

Ces modules ne seront créés qu'après C1 à C5. Ce sont des candidats, pas encore une architecture.

| Candidat | Responsabilité unique | Remplace ou absorbe |
|---|---|---|
| Registre d'identités | Attribuer et conserver des identifiants stables ; correspondance ancien → nouveau au chargement | Réattribution dans `game_scene._load` |
| Horloge de simulation | Fournir heure, jour, semaine, mois, année simulés et cadencer les traitements quotidiens et mensuels dans un ordre fixe | Rôle implicite de `_end_of_day`, `_effects_acc`, `_eco_due` |
| Grand livre | Enregistrer toute recette et dépense de la ville, par catégorie | Écritures directes de `_money` |
| Démographie | Naissances, décès et vieillissement des ménages | — (absent aujourd'hui) |
| Bus d'événements utilisé | Diffuser les faits de simulation aux abonnés (journal, indicateurs, interface) | `events.posted` sans abonné, appels directs `events` → `missions` |

**Pas de nouveau module** pour l'état des bâtiments ni pour la population : ils se consolident dans les modules existants (`city_life`, `citizens` et `households`), conformément à D2 et D3.

---

## 12. Limites de cette phase

- Les relevés sont textuels. Les accès dynamiques (`get(…)`, `call(…)`) et les écritures par variables locales ont été cherchés à la main pour l'état des bâtiments, la caisse et la population seulement.
- Aucun essai d'exécution n'a été fait pour confirmer DS-2, DS-4 ou l'effet en jeu de §7.1 : ce sont des déductions.
- Les dossiers `outils/` et `addons/` n'entrent pas dans la cartographie de la simulation. Seul l'autoload `SimpleGrass` (A12) touche le projet.
