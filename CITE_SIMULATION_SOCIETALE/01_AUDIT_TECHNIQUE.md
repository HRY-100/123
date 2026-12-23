# CITÉ — 01 · Audit technique (Phase 1)

| | |
|---|---|
| Date | 9 décembre 2026 |
| Statut | **À valider par le propriétaire** |
| Référence technique | `CITE-gestion-etat.zip` (dernière archive livrée), SHA-256 `65006cbc0f73e2bc32c3229a4768620199a5aa301e874aecae8aa17b215d9b1d`, 39 182 647 octets |
| Référence fonctionnelle | `CITE_Cahier_des_charges_simulation_societale_v1.docx` (v1.0, 9 déc. 2026) |
| Méthode | Lecture statique du code extrait (copie de travail isolée). Aucune modification de fichier source. Aucun test lancé pendant cette phase. |

Légende utilisée dans tout le document :
- **VÉRIFIÉ** : constaté directement dans le code (fichier et ligne donnés).
- **DÉDUIT** : conclusion tirée de plusieurs éléments du code.
- **NON VÉRIFIÉ** : demande une exécution ou un test.

---

## 1. Identification de la version

| Élément | Valeur | Statut |
|---|---|---|
| Révision documentaire | LISEZ-MOI « Révision 17 — Gestion d'état » ; audit historique jusqu'à D16 | VÉRIFIÉ |
| Format de sauvegarde | `SAVE_VERSION := 10` (`bench/city_data.gd:71`) | VÉRIFIÉ |
| Moteur | Godot 4.7, Forward+ (`project.godot`, `config/features`) | VÉRIFIÉ |
| Scène principale | `res://bench/game_scene.tscn` → un seul nœud `GameScene` portant `game_scene.gd` | VÉRIFIÉ |
| Contenu de l'archive | 618 fichiers, 101 scripts `.gd`, 25 scènes `.tscn` | VÉRIFIÉ |

### Écart avec les références historiques
- **Dépôt GitHub `isi0s8101/CITE`** : d'après le compte rendu transmis, il a été alimenté avec `CITE-extensions.zip` (révision 14 : 616 fichiers, 99 scripts). L'archive de référence en est 3 révisions plus loin. **DÉDUIT** : le dépôt ne contient ni les révisions 15 à 17, ni `outils/tests/test_etat.gd`, ni `outils/tests/capture_fx.gd`. **NON VÉRIFIÉ** : je n'ai pas accès au dépôt depuis cette session.
- **Révisions 15 à 17 absentes du dépôt** :
  - 15 : pictogrammes d'alerte, effets de chantier et d'incendie ;
  - 16 : points de vie des bâtiments, suie, variantes ;
  - 17 : remise à zéro de la flotte, incidents sauvegardés, validation des sauvegardes.
- **`project.godot` contient un autoload `SimpleGrass`** et des `shader_globals` `sgt_*`. L'extension SimpleGrassTextured les a ajoutés automatiquement à l'ouverture de l'éditeur (révision 14). **VÉRIFIÉ** : aucun script de `bench/` n'utilise ce singleton. Ce point figure aussi parmi les anomalies.

---

## 2. Arborescence

```
CITE/
├── project.godot, export_presets.cfg, LISEZ-MOI.md
├── bench/        30 scripts du jeu + 4 scènes (game_scene, bench_scene, combined_scene, sim_benchmark)
├── outils/       18 scripts de tests et captures (outils/tests/), générateur de textures (gen_textures.py)
├── addons/       53 scripts tiers : terrain_3d (GDExtension + scripts éditeur), PlantGenerator,
│                 SunshineClouds2, simplegrasstextured ; 21 scènes tierces
├── textures/     textures PBR procédurales (façades, toits, routes, sol, béton, pierre, bois…)
└── docs/         AUDIT_TECHNIQUE_PHASE0.md (D0–D16), REGISTRE_DONNEES.md, PROMPT_MAITRE.txt
```

## 3. Organisation des scènes

| Scène | Rôle | Statut |
|---|---|---|
| `bench/game_scene.tscn` | Jeu. Un seul nœud racine (Node3D + `game_scene.gd`) ; **tout le reste est créé par code** dans `_ready()` | VÉRIFIÉ |
| `bench/bench_scene.tscn` | Banc d'essai du rendu (ville procédurale, caméra en spirale) | VÉRIFIÉ |
| `bench/sim_benchmark.tscn` | Banc d'essai du trafic seul | VÉRIFIÉ |
| `bench/combined_scene.tscn` | Rendu + trafic combinés (mesures) | VÉRIFIÉ |
| 21 scènes `addons/` | Docks, exemples et outils des extensions ; non utilisées par le jeu | VÉRIFIÉ (aucune référence depuis `bench/`) |

**Conséquence (DÉDUIT)** : aucune scène ne sert d'appui à l'architecture. La structure de nœuds n'existe qu'à l'exécution, ce qui oblige à lire le code pour la connaître.

---

## 4. Inventaire des scripts du jeu (`bench/`)

### 4.1 Chaîne d'héritage du nœud de jeu (VÉRIFIÉ, lignes `extends`)

```
Node3D
 └─ bench_scene.gd (896 l.)     rendu de base : shaders façade, matériaux PBR, MultiMesh, caméra banc
     └─ city_data.gd (1277 l.)  constantes, grilles, état global (variables membres), journal
         └─ city_terrain.gd (1030 l.)  relief, Terrain3D / sol de secours, eau, ciel, lumière, jour/nuit
             └─ city_build.gd (2426 l.)  construction, routes, zonage, croissance, rendu des blocs, alertes, effets
                 └─ city_life.gd (1666 l.)  statistiques, flux mensuels, événements, effets, PV, migrations
                     └─ game_scene.gd (1826 l.)  orchestration, boucle, UI, sauvegarde/chargement
```
Au total, environ 9 100 lignes forment **un seul objet** à l'exécution (`game`).

### 4.2 Modules enfants (instanciés dans `game_scene._ready`, `game_scene.gd:6-82`, VÉRIFIÉ)

| Script | Type | Responsabilité | Lignes |
|---|---|---|---|
| `city_sim.gd` | Node3D | Trafic routier : réseau, véhicules, feux, priorités, stationnement physique ; calcul sur `WorkerThreadPool` | 1149 |
| `ui_fx.gd` | Node | Icônes SVG, animations d'interface | 265 |
| `weather.gd` | Node3D | Météo **visuelle** (pluie, état 0–2) | 95 |
| `peds.gd` | Node3D | Piétons affichés | 323 |
| `fleet.gd` | Node3D | Bus, lignes, voyageurs, camions de livraison, bennes, véhicules de secours, épaves | 780 |
| `dispatch.gd` | Node | Incidents (incendie, malaise, accident, cambriolage), envoi des unités, résultats | 640 |
| `routes.gd` | RefCounted | Distances sur le réseau routier (BFS, cache) | 217 |
| `events.gd` | RefCounted | Journal : bandeaux, Quotidien, compteurs par type | 184 |
| `economy.gd` | RefCounted | Entreprises (type, activité, trésorerie, faillite), comptes stockés dans le dictionnaire du bâtiment | 249 |
| `citizens.gd` | Node | Agents individuels (≤ 10 000) + groupes ; emploi, école, trajets, modes, stationnement | 1151 |
| `households.gd` | RefCounted (dans `citizens.hh`) | Ménages : profil, revenu, loyer, taux d'effort, logement social | 243 |
| `flanerie.gd` | Node | Caméra à pied | 145 |
| `game_ui.gd` | CanvasLayer | Menus, fiche bâtiment, réglages | 1401 |
| `diagnostics.gd` | CanvasLayer | Mesures, qualité, ville automatique de test | 513 |
| `missions.gd` | CanvasLayer | Missions, dilemmes | 927 |
| `gestion.gd` | CanvasLayer | Tableau de bord (finances, population, mobilité, alertes) | 1585 |
| `loading.gd` | CanvasLayer | Écran de chargement | 245 |

Autres : `building_kit.gd` (1697 l., maillages et shaders statiques), `quality_settings.gd`, `perf_logger.gd`, `benchmark_runner.gd`, `sim_benchmark.gd`, `combined_scene.gd`, `tutorial.gd`.

### 4.3 Scripts tiers (`addons/`, 53)
- Le jeu instancie Terrain3D par `ClassDB` dans `city_terrain._t3d_build` (`city_terrain.gd:477`), avec un sol de secours si l'extension manque. **VÉRIFIÉ**
- PlantGenerator, SunshineClouds2 et SimpleGrassTextured ne servent que dans l'éditeur ; aucun script de `bench/` ne les référence. **VÉRIFIÉ**
- Je ne les ai pas audités fonctionnellement (hors périmètre).

---

## 5. Responsabilités par système

Pour chaque système : où il est initialisé, quand il tourne, ce qu'il lit et écrit, comment il est sauvegardé.

| Système | Init. | Cadence | Lit | Écrit | Sauvegarde / restauration |
|---|---|---|---|---|---|
| **Construction et croissance** (`city_build`) | `_ready` puis `_start_roads` | `_spawn_one` toutes les 0,3 s de jeu (`GROW_EVERY`, `city_data.gd:61`) ; chantiers chaque image (`_advance_city`, `city_life.gd:319`) | `_zone`, `_road`, `_land`, demande | `_bld` (dictionnaires), `_lot`, `_dirty` | Bâtiments sérialisés dans `buildings` (`game_scene.gd:758`) ; ids **réattribués** au chargement |
| **Rendu des blocs** (`_rebuild_chunk`, `city_build.gd:825`) | `_dirty` | 2 blocs reconstruits au plus par image | `_bld`, matériaux | nœuds MultiMesh | Recalculé |
| **Statistiques** (`_compute_stats`, `city_life.gd:8`) | — | Toutes les 0,5 s réelles | `_bld`, `citizens` | `_pop`, `_jobs`, `_housing`, `_unemployment`, `_avg_sat`… | Recalculé |
| **Effets urbains** (`_effects_stage`, `city_life.gd:911`) | — | 8 étapes, une par image, cycle d'environ 1 s | grilles, `_bld` | `_cov` (5 cartes), `_noise`, `_pollution`, `_land`, `_crime`, satisfaction, `b.sick` | Recalculé |
| **Population agrégée** | `_residents` (`city_data.gd:899`) | Chaque image, migration continue (`city_life.gd:335-345`) | `_avg_sat`, `_vacancy`, `_unemployment`, `_housing` | `_residents` | `residents` sauvegardé |
| **Agents et ménages** (`citizens` + `households`) | `setup` | 1/8 des agents par image (`BATCHES`) ; `on_day` (`citizens.gd:514`) | `_residents`, `_jobs`, `_bld`, `routes`, `_sim` | `_home`, `_age`, `_job`, `_work`, ménages, trajets | `people` : n, home, age, job, start, hh, hh_n, hh_home, hh_prof, work (`citizens.gd:1080`) ; liens par rang |
| **Économie** (`economy.on_day`, `economy.gd:160`) | `setup` | Quotidienne (image suivant la fin de journée) | revenu médian, foncier, activité | `b.et`, `b.ea`, `b.ec`, `b.er`… ; faillite → `_degrade` | Clés `et/ea/ec` dans chaque bâtiment |
| **Finances municipales** (`_monthly_flows`, `city_life.gd:103`) | — | Calculées chaque jour, appliquées par 1/30 | `_tax`, `_budget`, `_bld`, ménages, prêts, contrats | `_money`, `_last_net`, flux | `money`, `tax`, `budget`, `loans`, `contracts` |
| **Événements de ville** (`_monthly_events`, `city_life.gd:478`) | — | Quotidien (scale 1/30) | couvertures | incendies, cambriolages, `_daily_wear` | `fire` par bâtiment |
| **PV des bâtiments** (`_hurt`, `_daily_wear`, `city_life.gd:699, 714`) | — | Quotidien ; feu en continu via `dispatch._burn` | `_crime`, `b.sick`, `fire` | `b.hp`, `b.soot` ; effondrement | Clés facultatives `hp`, `so` |
| **Secours** (`dispatch`) | `setup` | `_tick` toutes les 0,5 s de jeu (`dispatch.gd:113`) | `_bld`, `_sim`, `fleet`, `routes` | incidents, statistiques, `b.fire` | `totals`, `last`, `open` (`dispatch.gd:563`) |
| **Flotte** (`fleet`) | `setup` | Chaque image ; `on_day` | lignes, `routes` | véhicules, voyageurs | Lignes seules ; véhicules recréés |
| **Trafic** (`city_sim`) | `add_child` | Pas fixe sur thread de travail (`_tick_task`, `city_sim.gd:314`) | `road_mask`, trajets déposés | positions des véhicules, statistiques | Non sauvegardé (recalculé) |
| **Journal** (`events`) | `setup` | Sur appel `post` (`events.gd:74`) | — | journal, compteurs, Quotidien | Non sauvegardé (vidé au chargement) |
| **Météo** (`weather`) | `setup` | Chaque image | — | effets visuels | `weather` (état) |
| **Missions / Gestion** | `setup` | `on_day` | presque tout l'état de `game` | leurs propres états | `missions`, `gestion` |

---

## 6. Chemins d'exécution principaux (VÉRIFIÉ)

### 6.1 Démarrage
```
GameScene._ready (game_scene.gd:6)
 ├─ LoadingScript → écran de chargement
 ├─ super._ready() → bench_scene/city_data/… (matériaux, ciel, modèles)
 ├─ City sim, ui_fx, carte des touches, UI, rendu
 ├─ weather, peds, fleet, dispatch, routes, events, economy, citizens, flanerie, game_ui, diagnostics, missions, gestion
 ├─ await _generate_terrain() (city_terrain.gd:105)
 ├─ _start_roads()
 └─ _booted = true → menu principal
```

### 6.2 Boucle par image (`game_scene._process`, `game_scene.gd:191`)
```
dt réel (plafonné à 0,1 s) ; sim_dt = dt × _sim_speed
1. caméra, ombres, nuit transmise au trafic
2. croissance : _spawn_one tant que _grow_acc ≥ 0,3 (8 essais au plus)
3. _advance_city(sim_dt) : chantiers, migration agrégée de _residents
4. toutes les 0,5 s réelles : _compute_stats
5. effets urbains : une étape par image (8 étapes)
6. fin de journée (_time / DAY_LENGTH, 120 s de jeu) → _end_of_day ; tous les 30 jours → _end_of_month
7. reconstruction de 2 blocs au plus
(modules enfants : leur propre _process — citizens, fleet, dispatch, peds, city_sim, weather)
```

### 6.3 Fin de journée (`city_life._end_of_day`, `city_life.gd:191`)
```
_monthly_flows → _money += net/30
_monthly_events(1/30)  → _daily_wear, incendies, cambriolages (hors secours)
missions.on_day
economy.on_day         (reporté à l'image suivante, sauf rattrapage)
citizens.on_day        → households.compute (revenus, loyers), _daily_moves (1/30 des ménages)
fleet.on_day, dispatch.on_day, events.weekly_summary (tous les 7 j), gestion.on_day
```

### 6.4 Fin de mois (`_month_update`, `city_life.gd:223`)
Prêts, contrats, humeur, demande, puis pour chaque bâtiment : densification, montée de niveau, dégradation (`_degrade`, `city_life.gd:176`), expulsions (`_evict`).

### 6.5 Chaîne de la fermeture d'entreprise (exemple du cahier des charges)
```
economy.on_day → trésorerie < CASH_FAIL → bankrupt(id) (economy.gd:228)
  ├─ events.post("faillite")                         [journal uniquement]
  ├─ nouveau type d'entreprise, activité 0,6, trésorerie remise   [repreneur immédiat]
  └─ game._degrade(id) → b.bad += 1
Effets en aval (DÉDUIT, par recalcul et non par événement) :
  citizens._scan_dest / _check_work (jour suivant) : postes du bâtiment = capacité × activité
    → salariés en trop « désaffectés » (_unassign), puis chômeurs si aucun poste ailleurs
  households.compute (jour suivant) : revenu recalculé (salaire → allocation chômage)
  _monthly_flows : impôt des entreprises recalculé
```
Les conséquences existent, mais elles naissent de **recalculs périodiques**, pas d'un événement transmis d'un système à l'autre (VÉRIFIÉ : le signal `events.posted` n'a **aucun abonné**, cf. §9).

### 6.6 Sauvegarde et chargement
- **Sauvegarde** (`_save`, `game_scene.gd:758`) : un dictionnaire JSON écrit **directement** dans `user://ville_<n>.json`, plus une vignette.
- **Chargement** (`_load`, `game_scene.gd:832`), dans l'ordre :
  1. lecture du JSON et contrôle de version ;
  2. `_save_problem` (`game_scene.gd:803`) : contrôle des champs **avant** d'effacer la ville ;
  3. vidage de la ville en cours ;
  4. terrain régénéré si la carte ou la graine changent ;
  5. grilles, puis bâtiments (ids réattribués, table `ids[rang] = id`) ;
  6. finances, puis `fleet.reset_city` + `fleet.load_data`, puis `dispatch.load_data(d, ids)`, puis `citizens.load_data(people, ids)`.

---

## 7. Flux de données et état partagé

### 7.1 État central (VÉRIFIÉ, variables membres de `city_data.gd`)
- **Grilles 64 × 64** (`N := 64`, `CELL := 12.0`, soit 768 m de côté) : `_road`, `_zone`, `_zdens`, `_oneway`, `_rbt`, `_lot`, `_land`, `_pollution`, `_noise`, `_crime`, `_cov` (5 cartes à la suite), `_misery`.
- **`_bld`** : dictionnaire `id → Dictionary`. Les modules y ajoutent leurs propres clés :
  - `economy` : `et`, `ea`, `ec`, `er`, `ek`, `ew` ;
  - logement social : `soc` ;
  - PV : `hp`, `soot` ;
  - effets : `sick`, `power`, `water`, `sat`, `lit_lvl`, `stage`.
- **Agrégats** : `_pop`, `_residents`, `_housing`, `_jobs`, `_unemployment`, `_avg_sat`, `_money`, `_homeless`.

### 7.2 Accès
- **VÉRIFIÉ** : chaque module reçoit `game` par `setup(g)` et lit et écrit directement ses membres (`game._bld`, `game._residents`, `game._money`, `game._sim._v_on`…).
- **Conséquence (DÉDUIT)** : aucune frontière de données ; une même structure a plusieurs écrivains (exemple : `_residents` est écrit par `city_life.gd:345`, `city_build.gd:814` et `citizens.gd:359`).

### 7.3 Thread de travail
- **VÉRIFIÉ** : `city_sim` dépose les entrées dans des tampons `_pending_*` et ne les applique qu'entre deux calculs (`city_sim.gd:259-312`). C'est un bon modèle.
- **Écart (VÉRIFIÉ)** : `dispatch._new_accident` (`dispatch.gd:215`) lit `game._sim._v_on` et `_v_seg` depuis le thread principal sans vérifier qu'aucun calcul n'est en cours. Or ces tableaux sont modifiés par élément dans le thread de travail (`city_sim.gd:430, 560-561, 637`). Voir §10, R5.

---

## 8. Sauvegardes

| Donnée | Persistée | Restaurée | Remarque |
|---|---|---|---|
| Grilles route, zone, densité, sens uniques, ronds-points | oui (base64) | oui | VÉRIFIÉ |
| Bâtiments (type, position, taille, étages, couleur, niveau, `bad`, feu, chantier, densité, entreprise, social, PV, suie) | oui | oui, **nouveaux ids** | VÉRIFIÉ |
| Agents et ménages (≤ 10 000) | oui (`people`) | oui, par rang de bâtiment | VÉRIFIÉ |
| Habitants en groupes | non | déduits de `residents` | VÉRIFIÉ (`citizens.gd:13`) |
| Incidents ouverts | oui (`dispatch.open`, révision 17) | oui ; secours renvoyés | VÉRIFIÉ ; test `test_etat` 11/11 au moment de la livraison |
| Véhicules (bus, camions, secours) | non | recréés | VÉRIFIÉ |
| Journal / Quotidien | non | vidé | VÉRIFIÉ (`game_scene.gd:170`) |
| Couvertures, pollution, foncier, criminalité, maladie, satisfaction | non | recalculées | VÉRIFIÉ |
| Trafic | non | recalculé | VÉRIFIÉ |
| Statistiques de trajets (`trips_last`), stationnement du jour | non | remis à zéro | DÉDUIT |

**Compatibilité** : formats 1 à 10 acceptés. Les clés absentes reçoivent une valeur par défaut, et un fichier fait par une version plus récente est refusé. **VÉRIFIÉ** (`game_scene.gd:832` et suivantes ; `test_compat` réussi à la révision 17).

**Fragilités** :
- écriture non atomique, ni fichier temporaire ni copie de secours (VÉRIFIÉ, `game_scene.gd:791`) ;
- toutes les valeurs numériques transitent par JSON en flottants (DÉDUIT) ;
- ids recréés au chargement, donc aucun identifiant stable entre deux sessions (VÉRIFIÉ).

---

## 9. Interfaces et événements

- **Signaux internes au jeu** : `events.posted` (`events.gd:15`), `quality_settings.preset_changed`, `benchmark_runner.started/finished`. **VÉRIFIÉ** : `posted` n'a aucun `connect` dans le projet ; le journal sert d'affichage, pas de bus entre systèmes.
- **Connexions** : 61 appels `.connect(`, presque tous des boutons d'interface (game_scene 15, gestion 18, game_ui 11, missions 5…).
- **Interface** : `gestion.gd`, `game_ui.gd` et `missions.gd` lisent directement l'état de `game` et des modules. Règles métier et affichage sont parfois mêlés : par exemple, les seuils d'alerte de Gestion sont calculés dans `gestion._alerts` (DÉDUIT, `gestion.gd:571`).
- **Entrées** : carte des touches créée par code (`_setup_input_map`).

---

## 10. Dépendances

```
game (chaîne d'héritage)
 ├── city_sim  ◄── citizens (trajets voiture), dispatch (lecture véhicules), missions/gestion (statistiques)
 ├── routes    ◄── citizens, fleet, dispatch
 ├── citizens ─► households, routes, city_sim, peds, fleet (bus), economy (postes via _bld)
 ├── economy   ◄── citizens (revenu médian), game (_degrade)
 ├── dispatch ─► fleet, routes, city_sim, game (_fire_destroy, _hurt, _log_event)
 ├── fleet    ─► routes, city_sim (cession de passage), game
 ├── events    ◄── tous (post)
 └── gestion, missions, game_ui, diagnostics ─► lecture de presque tout
```
- **Dépendances circulaires d'appel (VÉRIFIÉ)** : `game ↔ citizens`, `game ↔ dispatch`, `game ↔ economy`. Chaque module appelle `game`, qui l'appelle en retour. Cela ne bloque pas Godot (pas d'import circulaire de classe), mais l'ordre des appels devient implicite.
- **Dépendances externes** : Terrain3D 1.1.0 (binaires Windows et Linux x86_64 seulement), avec un sol de secours si l'extension manque (VÉRIFIÉ). Autoload `SimpleGrass` (extension), non utilisé par le jeu (VÉRIFIÉ).

---

## 11. Anomalies constatées

| # | Anomalie | Preuve | Statut | Conséquence |
|---|---|---|---|---|
| A1 | **Deux sources de vérité pour la population.** `_residents` (flottant, migration continue) pilote les agents et groupes ; `_pop` vient de `_compute_stats` ; les agents ont leur propre compte. | `city_data.gd:899`, `city_life.gd:62, 345`, `citizens.gd:575` | VÉRIFIÉ | Arrivées et départs ne naissent pas des décisions des ménages, mais d'un flux agrégé ; risque d'écart entre compteurs. |
| A2 | **Aucune naissance, aucun décès, aucun vieillissement.** L'âge vaut 0, 1 ou 2, fixé à la création de l'agent. | `citizens.gd:66, 385` ; aucune occurrence de transition d'âge | VÉRIFIÉ | Exigence centrale du cahier des charges (§2) absente. |
| A3 | **Deux mécanismes d'état des bâtiments** : `bad` (paliers 0–6, abandon, ruine) et `hp`/`soot` (révision 16) coexistent sans lien. | `city_life.gd:176`, `city_life.gd:699` | VÉRIFIÉ | Responsabilité dupliquée ; un bâtiment peut être « abandonné » à 100 PV, ou à 5 PV sans être abandonné. |
| A4 | **Emploi apparié par cible globale**, pas par poste. Embauches et licenciements visent `jobs_target`, dérivé de `game._jobs` agrégé, en choisissant les agents au hasard parmi 4 tirés. | `citizens.gd:577-620` | VÉRIFIÉ | Pas de poste identifié (« un poste, un titulaire » du cahier des charges non garanti) ; licenciement non relié à une entreprise précise. |
| A5 | **Faillite : repreneur instantané.** | `economy.gd:237-240` | VÉRIFIÉ | Pas de local vacant ni de délai ; la chaîne « fermeture → chômage » est atténuée. |
| A6 | **Bus d'événements inexistant** (signal sans abonné). | `events.gd:15`, aucun `posted.connect` | VÉRIFIÉ | Les interactions passent par des appels directs et des recalculs. |
| A7 | **Météo sans effet sur la simulation.** | `_weather` utilisé seulement par game_scene, city_data, game_ui, diagnostics | VÉRIFIÉ | Exigence « canicule, épisodes extrêmes » absente. |
| A8 | **Écriture de sauvegarde non atomique.** | `game_scene.gd:791` : `FileAccess.open(…, WRITE)` direct | VÉRIFIÉ | Un arrêt brutal pendant l'écriture peut corrompre l'emplacement. |
| A9 | **Lecture non synchronisée de données du thread de trafic.** | `dispatch.gd:215` contre `city_sim.gd:430, 560, 637` | VÉRIFIÉ (code), effet NON VÉRIFIÉ | Valeurs incohérentes possibles ; risque de plantage NON VÉRIFIÉ. |
| A10 | **`_new_game` vide encore `_fleet.lines`** après `_clear_city → reset_city`. | `game_scene.gd:107` | VÉRIFIÉ | Redondant, sans effet néfaste. |
| A11 | **Sauvegarde d'une ville sans agents** : `Marshalls.raw_to_base64` reçoit des tableaux vides, d'où des erreurs dans la console. | `citizens.gd:1093` ; observé pendant `test_etat` | VÉRIFIÉ (observé) | Sauvegarde produite quand même ; bruit dans les journaux. |
| A12 | **Autoload `SimpleGrass` chargé en jeu** sans utilisation. | `project.godot` `[autoload]` | VÉRIFIÉ | Coût de démarrage et risque de dépendance inutile. |
| A13 | **Ids de bâtiments non stables entre sessions.** | `_load` réattribue `_next_id` | VÉRIFIÉ | Contraire au principe « identifiants stables » du cahier des charges ; toute référence externe doit passer par une table de rangs. |
| A14 | **Plantage du rendu logiciel** de l'environnement de test lors d'une capture rapprochée après la révision 16 (données d'instance sur les MultiMesh). | Session du 5 déc., révision 16 | NON VÉRIFIÉ sur GPU réel | À contrôler en priorité sur la GTX 1050 Ti. |

---

## 12. Risques techniques

| # | Risque | Niveau | Justification |
|---|---|---|---|
| R1 | **Couplage par objet global** : 6 scripts en héritage et environ 15 modules qui écrivent dans `game` | Élevé | Toute modification d'une structure (`_bld`, grilles) touche plusieurs systèmes ; régressions en cascade (cahier des charges §14). |
| R2 | **Fichiers très longs** : `city_build` 2426 l., `game_scene` 1826, `building_kit` 1697, `city_life` 1666, `gestion` 1585 | Moyen | Lecture et revue difficiles ; mélange rendu et règles métier dans `city_build`. |
| R3 | **Couverture de tests périmée** : seuls `test_etat`, `test_phase45` et `test_compat` ont tourné sur la révision 17 | Élevé | `test_run`, `test_audit`, `test_input`, `test_ui`, `test_menages`, `test_phase2/3/3b` non relancés depuis la révision 9 (Terrain3D). |
| R4 | **Performances non mesurées** sur la machine cible depuis les révisions 10 à 16 (graphismes, particules, données d'instance) | Élevé | Dernière mesure : environ 34 ms GPU par image (GTX 1050 Ti), avant ces ajouts. |
| R5 | **Concurrence** : lecture hors synchronisation des tableaux du trafic (A9) | Moyen | Faible fréquence (génération d'accidents), mais risque de plantage. |
| R6 | **Sauvegarde** : non atomique (A8), flottants JSON, pas de migration explicite par version (valeurs par défaut implicites) | Moyen | Le cahier des charges exige des migrations explicites. |
| R7 | **Plafond d'agents** `INDIV_MAX = 10 000` puis groupes | Info | Choix assumé (décision du 4 déc.) ; la cible de 25 000 habitants du cahier des charges reposera en partie sur les groupes. |
| R8 | **Extensions tierces** dans `project.godot` (autoload, shader globals) | Faible | Peuvent casser l'ouverture si une extension manque. |

---

## 13. Tests disponibles

| Script | Domaine | Dernier passage connu |
|---|---|---|
| `test_etat.gd` | Changement de ville, incidents sauvegardés, sauvegarde endommagée | Révision 17 : 11/11 |
| `test_phase45.gd` | Éclairage, délinquance, secours, réseaux, sauvegarde 10 | Révision 17 : 29/29 |
| `test_compat.gd` | Ancienne sauvegarde | Révision 17 : OK |
| `test_phase3b.gd`, `test_phase3.gd`, `test_phase2.gd`, `test_menages.gd` | Mobilité, économie, ménages | Avant la révision 9 (non relancés) |
| `test_run.gd`, `test_audit.gd`, `test_input.gd`, `test_ui.gd`, `test_ui_rapide.gd` | Boucle complète, entrées, interface | Avant la révision 9 |
| `diag_moral.gd`, `sonde_phase2.gd`, `prof_gestion.gd` | Sondes et calibrage | — |
| `capture_*.gd` | Captures visuelles | Révision 15–16 (partiel) |

---

## 14. Limites de l'analyse

- Analyse **statique** : aucune exécution pendant cette phase. Les résultats de tests cités viennent des livraisons précédentes.
- Les 53 scripts tiers n'ont été examinés que sous l'angle de leur intégration.
- Le dépôt GitHub n'est pas accessible depuis cette session : l'écart de version (§1) est déduit.
- Les comportements d'équilibrage (flux, taux, seuils) ont été identifiés mais pas jugés : c'est l'objet des phases 2 et 5.
- Les numéros de ligne correspondent à l'archive de référence ; ils changeront avec toute modification.

## 15. Conclusions

1. **Le socle est riche et cohérent au niveau fonctionnel** : construction, trafic à agents, ménages, emploi et école, entreprises, loyers, secours avec dispatch, réseaux, PV des bâtiments, sauvegarde versionnée avec validation.
2. **L'architecture est celle d'un objet global** : héritage en chaîne et modules qui écrivent directement dans `game`. C'est le principal frein à l'intégration progressive voulue par le cahier des charges.
3. **Les manques structurants pour les huit dimensions sont les suivants :**
   - aucune démographie dynamique (naissances, décès, vieillissement) ;
   - pas d'identifiants stables ;
   - emploi apparié par cible globale ;
   - aucun bus d'événements inter-systèmes ;
   - météo purement visuelle ;
   - deux sources de vérité pour la population ;
   - deux mécanismes d'état des bâtiments.
4. **Avant tout développement**, il faut relancer toute la suite de tests et mesurer les performances sur la machine cible (lot L0 du cahier des charges).

## 16. Points nécessitant une décision du propriétaire

| # | Question | Pourquoi |
|---|---|---|
| D1 | Le dépôt GitHub doit-il être mis à jour avec la révision 17 avant la suite ? | Sinon, code et documentation divergent. |
| D2 | Faut-il garder `bad` (paliers) et `hp` (PV) tous les deux, ou les fusionner plus tard ? | Anomalie A3. La décision sera prise en phase 4, mais l'orientation compte dès la phase 2. |
| D3 | Population : `_residents` reste-t-il la référence (flux agrégé), ou la cible est-elle « agents et ménages d'abord, agrégats dérivés » comme le demande le cahier des charges (§0.2) ? | Anomalie A1 ; elle conditionne la démographie. |
| D4 | Autoriser une campagne d'exécution des tests existants (sans modification du code) pendant la phase 2 ? | Pour classer « EXISTANT » ou « NON VÉRIFIÉ » sur des preuves d'exécution. |
