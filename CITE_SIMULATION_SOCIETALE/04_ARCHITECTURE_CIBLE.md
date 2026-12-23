# CITÉ — Phase 4 : architecture cible

Rédigé le 9 décembre 2026. Base : révision 17 (SHA-256 `65006cbc…d9b1d`), phases 1 à 3 validées, décisions D1 à D4. Aucun fichier source modifié.

**Notation.**
- Une fonction suivie de son fichier et de sa ligne **existe** dans la révision 17.
- Une fonction marquée **(nouveau)** est une proposition : elle n'existe pas encore.
- Les valeurs numériques nouvelles sont des **paramètres initiaux à équilibrer**.

---

## 1. Principes

1. **Faire évoluer, pas reconstruire.**
   - La chaîne d'héritage `bench_scene → … → game_scene` est conservée telle quelle : elle porte le rendu, la construction et les outils, et elle fonctionne (phase 2 : 9 tests réussis).
   - **Elle ne grossit plus** : toute règle nouvelle va dans un module enfant.
2. **Un écrivain par donnée.** Chaque donnée partagée a un propriétaire unique (§4). Les autres modules la lisent, ou demandent sa modification par une fonction du propriétaire.
3. **Trois couches séparées** (§2) :
   - **état et règles** : ce qui est sauvegardé et calculé ;
   - **orchestration** : quand chaque règle s'applique ;
   - **présentation** : rendu et interface, en lecture seule sur la simulation, sauf par des commandes explicites du joueur.
4. **Temps simulé unique.** Toute règle de simulation est cadencée par l'horloge simulée, jamais par le temps réel.
5. **Les totaux sont calculés, jamais écrits** : population, chômage, sans-abri et caisse découlent de leurs sources (D3).
6. **Peu de nouveaux modules.** Quatre fichiers nouveaux, chacun justifié par un manque constaté en phase 3 (§3.2). Le reste se consolide dans l'existant.
7. **Compatibilité.**
   - Toute ancienne sauvegarde (versions 1 à 10) reste chargeable par une chaîne de migrations (§8).
   - L'interface existante (Gestion, fiches, vues) continue de fonctionner pendant toute la transition.

---

## 2. Vue en couches

```mermaid
flowchart TB
  subgraph PRES["Présentation (lecture seule + commandes)"]
    UI[game_ui · gestion · missions (affichage) · tutorial · diagnostics]
    RENDU[city_build (rendu des façades) · ui_fx · peds · weather · flanerie · fleet (affichage)]
  end
  subgraph ORCH["Orchestration"]
    CLK[sim_clock (nouveau)<br/>temps simulé, ordre fixe des traitements]
  end
  subgraph REGLES["Règles de simulation"]
    DEM[demography (nouveau)]
    CIT[citizens + households]
    ECO[economy]
    DIS[dispatch]
    VIE[city_life : bâtiments, effets, indicateurs, politiques]
    SIM[city_sim (trafic, tâche de fond)]
  end
  subgraph ETAT["État partagé et services"]
    REG[registry (nouveau)<br/>identifiants]
    LED[ledger (nouveau)<br/>caisse]
    EV[events : bus d'événements]
    DATA[city_data : grilles, _bld (schéma documenté)]
    ROU[routes]
  end
  UI -- commandes --> VIE
  UI -- lit --> ETAT
  CLK --> REGLES
  REGLES --> ETAT
  REGLES -- publie --> EV
  EV -- abonnés --> UI
  EV -- abonnés --> VIE
```

**Règle de dépendance.**
- Une couche ne dépend que des couches situées **en dessous** d'elle.
- La présentation n'écrit dans la simulation que par les **commandes** du §6.4.
- Les règles ne connaissent pas l'interface : elles publient des événements.

---

## 3. Modules

### 3.1 Inventaire cible

| Module | Statut | Couche | Changement principal |
|---|---|---|---|
| Chaîne `game` (bench_scene … game_scene) | Conservé | Rendu, outils, sauvegarde | Ne grossit plus ; `_end_of_day` délègue à l'horloge ; sauvegarde atomique et migrations |
| `city_data.gd` | Conservé | État | Schéma de `_bld` documenté et accesseurs (§5) |
| `city_life.gd` | Consolidé | Règles | Seul écrivain de l'état des bâtiments (D2) ; indicateurs dérivés ; effets des politiques sortis de `missions` |
| `citizens.gd` + `households.gd` | Consolidés | Règles | Source unique de population (D3) ; identifiants stables ; ménages pondérés au-delà de 10 000 agents |
| `economy.gd` | Consolidé | Règles | Postes individuels ; salaire unique ; reprise après faillite différée |
| `dispatch.gd` | Consolidé | Règles | Dommages via `city_life` ; lecture du trafic sur instantané |
| `city_sim.gd` | Consolidé | Règles | Publie un instantané pour les lecteurs extérieurs |
| `events.gd` | Consolidé | Service | Devient le bus d'événements : enregistrement structuré, signal `posted` réellement utilisé |
| `routes.gd`, `fleet.gd`, `peds.gd`, `weather.gd` | Conservés | Service / présentation | `weather` expose un état lisible par les règles (phase 5, dimension Environnement) |
| `game_ui.gd`, `gestion.gd`, `missions.gd`, `diagnostics.gd`, `tutorial.gd`, `ui_fx.gd`, `flanerie.gd` | Conservés | Présentation | Plus aucune écriture directe de `_money`, `_mood`, `_tax`, `_demand_bonus` |
| `sim_clock.gd` | **Nouveau** | Orchestration | — |
| `registry.gd` | **Nouveau** | État | — |
| `ledger.gd` | **Nouveau** | État | — |
| `demography.gd` | **Nouveau** | Règles | — |

### 3.2 Justification des quatre nouveaux fichiers

| Fichier | Manque constaté (phase 3) | Pourquoi pas dans un module existant |
|---|---|---|
| `sim_clock.gd` | Ordre quotidien implicite, double appel de `economy.on_day`, effets cadencés en temps réel (§7.3-7.4, DS-3, DS-4) | L'orchestration est aujourd'hui dispersée dans `game_scene._process` et `city_life._end_of_day`. La remettre dans la chaîne la ferait grossir (principe 1). |
| `registry.gd` | Identifiants réattribués au chargement (A13, DS-6, COM-01) | Concerne bâtiments, ménages, personnes et entreprises à la fois : aucun module existant n'est propriétaire des quatre. |
| `ledger.gd` | Caisse écrite par 5 fichiers, aides non imputées (§5.1, SER-10, DS-7) | `_pay` (`game_scene.gd:562`) est un simple débit sans catégorie ni historique. Le grand livre a des données propres, à sauvegarder. |
| `demography.gd` | Naissances, décès et vieillissement absents (DEM-03 à 05) | `citizens.gd` fait déjà 1 151 lignes et traite les trajets ; le cycle de vie est une règle distincte, au rythme mensuel. |

Le bus d'événements, les indicateurs, l'état des bâtiments et les politiques **ne créent pas de fichier** : ils se consolident dans `events.gd` et `city_life.gd`.

---

## 4. Propriété des données (un écrivain par donnée)

| Donnée | Propriétaire unique | Fonction d'écriture | Lecteurs | Aujourd'hui (phase 3) |
|---|---|---|---|---|
| Identifiants (bâtiment, ménage, personne, entreprise) | `registry` | `new_id(kind)` (nouveau) | tous | réattribués dans `game_scene._load` |
| `_bld[id]` : géométrie, type, niveau | chaîne `game` (`city_build`) | `_place_*`, `_remove_building` (`city_build.gd:796`) | tous | inchangé |
| `_bld[id].hp`, `.occ` (statut d'occupation, nouveau) | `city_life` | `_hurt` (`city_life.gd:699`), `set_occupancy` (nouveau) | 9 modules | `bad` écrit par 3 chemins, dont `dispatch.gd:404` |
| `_bld[id].sat` | `city_life` | `_fx_sat` (`city_life.gd:1273`), `nudge_sat` (nouveau) | interface, citizens | écrite aussi par `dispatch.gd:442` |
| Ménages, personnes | `households` / `citizens` | `households.add` (`households.gd:86`), `remove` (`households.gd:143`) ; `demography` passe par elles | tous | inchangé, plus `_residents` |
| `_residents`, `_pop`, `_homeless`, chômage | **calculés** | `_compute_stats` (`city_life.gd:8`) | interface, missions | 3 écrivains de `_residents` |
| Caisse (`_money`) | `ledger` | `post(category, amount, cause)` (nouveau) | interface | 5 fichiers |
| Entreprises (`b.et`, `b.ea`, `b.ec`) | `economy` | `ensure` (`economy.gd:109`), `bankrupt` (`economy.gd:228`) | citizens, interface | inchangé |
| Incidents | `dispatch` | interne | fleet, interface | inchangé |
| Moral, impôts, bonus de demande | `city_life` | `apply_policy(fx)` (nouveau) ; `_change_tax` existant | interface | écrits par `missions.gd:656-784` |
| Historique des indicateurs | `city_life` | `record_day()` (nouveau) | gestion | tenu par `gestion._hist` (`gestion.gd:43`) |
| Temps simulé | `sim_clock` | `advance(sim_dt)` (nouveau) | tous | `_time` dans `game` |

---

## 5. Échanges de données structurés

### 5.1 Schéma de `_bld[id]`

Le dictionnaire est conservé, pour la compatibilité et parce que le coût de migration serait élevé (9 lecteurs). Il reçoit trois garanties :

1. **Liste des clés et de leur propriétaire**, dans l'en-tête de `city_data.gd` : `kind`, `x`, `z`, `w`, `d`, `floors`, `level`, `hp`, `occ`, `sat`, `fire`, `build`, `et`, `ea`, `ec`, `ew`…
2. **Accesseurs de lecture** pour les clés à valeur par défaut, par exemple `bld_hp(id)` (nouveau), au lieu de `float(b.get("hp", 100.0))` répété dans plusieurs fichiers.
3. **Écriture des clés d'état uniquement par le propriétaire** (§4). Un test vérifie qu'aucun autre fichier n'écrit `hp`, `occ` ni `sat` (§9).

### 5.2 Format d'un événement

Ce format remplace la paire `kind, text` actuelle de `events.post` (`events.gd:74`), en gardant la compatibilité.

| Champ | Type | Exemple |
|---|---|---|
| `kind` | texte (liste fermée `KINDS`, `events.gd:18`) | `"faillite"` |
| `day` | entier, jour simulé | 412 |
| `src` | texte, module émetteur | `"economy"` |
| `ids` | dictionnaire d'identifiants stables | `{"bld": 1803, "firm": 77}` |
| `vals` | dictionnaire de valeurs | `{"jobs": 12}` |
| `cause` | identifiant de l'événement déclencheur, ou −1 | 5531 |
| `text` | texte pour le journal (facultatif) | « Faillite : … » |

- La chaîne `cause` rend chaque conséquence **traçable** : faillite → licenciements → baisse de revenu → déménagement.
- `post(kind, text, n, vals)` reste accepté : l'ancien appel est converti en enregistrement avec `src = "?"`.

### 5.3 Instantané du trafic

À la fin de chaque tâche de fond, `city_sim` publie une copie des seules données lues par d'autres modules : `snapshot_segments` (nouveau), positions des véhicules en circulation, `stat_*`. `dispatch._new_accident` (`dispatch.gd:215`) lit cette copie, ce qui supprime A9. La copie est faite sur le fil principal, à l'endroit où les tampons `_pending_*` sont déjà échangés (`city_sim.gd:254-280`).

---

## 6. Orchestration et temps

### 6.1 Horloge simulée — `sim_clock.gd` (nouveau)

| Élément | Définition |
|---|---|
| Responsabilité | Tenir le temps simulé et appeler les traitements périodiques **dans un ordre fixe** |
| Données | `t` (secondes simulées, sauvegardé), `day`, `hour`, `month`, `year` (calculés) ; liste ordonnée des abonnés par cadence ; `catch_up_max` |
| Méthodes | `advance(sim_dt)` ; `subscribe(cadence, priority, callable)` ; `day()`, `hour()`, `month_of_year()`, `season()` ; `save_data()` / `load_data()` |
| Cadences | `frame` (chaque image, `sim_dt`), `tick` (toutes les 0,5 s simulées), `hour` (DAY_LENGTH / 24 = 5 s), `day` (120 s), `month` (30 jours), `year` (12 mois) |
| Dépendances | aucune, hormis `DAY_LENGTH` et `DAYS_PER_MONTH` (`city_data`) |
| Utilisateurs | `game_scene._process` (appelle `advance`) ; tous les modules de règles (abonnés) |
| Limites | Ne contient aucune règle métier. N'appelle rien hors des abonnés déclarés. |

### 6.2 Ordre quotidien fixe

Cet ordre remplace `_end_of_day` (`city_life.gd:191-213`) et `_eco_due` (`game_scene.gd:247-252`).

| Priorité | Traitement | Fonction | Pourquoi à cette place |
|---|---|---|---|
| 10 | Usure et réparation des bâtiments | `_daily_wear` (`city_life.gd:714`) | L'état physique précède l'occupation |
| 20 | Entreprises : comptes, embauches, faillites | `economy.on_day` (`economy.gd:160`) | Les postes doivent être connus avant les revenus |
| 30 | Ménages : revenus, loyers, déménagements | `citizens.on_day` (`citizens.gd:514`) | Utilise les postes du jour |
| 40 | Démographie (part quotidienne) | `demography.on_day` (nouveau) | Après les déménagements, pour ne pas compter deux fois |
| 50 | Transports et secours : bilans | `fleet.on_day` (`fleet.gd:644`), `dispatch.on_day` (`dispatch.gd:540`) | Bilans de la journée écoulée |
| 60 | Événements du jour | `_monthly_events(1/30)` (`city_life.gd:478`) | Après l'état économique et social |
| 70 | Indicateurs et historique | `_compute_stats` + `record_day` (nouveau) | Tout est à jour |
| 80 | Résumés, interface | `events.weekly_summary` (`events.gd:145`), `missions.on_day`, `gestion.on_day` | Présentation, en dernier |

- **Rattrapage.** À vitesse élevée, plusieurs jours peuvent passer dans une seule image. Chaque jour est alors traité en entier, dans cet ordre, avant le suivant.
- **Plafond `catch_up_max`** (paramètre initial : 4 jours par image). Au-delà, l'horloge ralentit au lieu de sauter des jours. Le résultat ne dépend donc plus de la vitesse (DS-3).

### 6.3 Effets urbains et indicateurs

- Les 8 étapes de `_effects_stage` (`city_life.gd:911`) restent étalées, une par image : c'est leur intérêt pour la fluidité.
- **Leur déclenchement passe au temps simulé** : une passe complète par heure simulée (5 s), au lieu d'une par seconde réelle (`game_scene.gd:234`).
- À ×1, cela fait une passe toutes les 5 s au lieu d'1 s. À ×8, une passe toutes les 0,6 s réelle, avec un plafond d'une passe par 8 images.
- Ces valeurs sont à mesurer en phase 7 avant d'être fixées.
- `_compute_stats` passe au `tick` simulé (0,5 s simulée) pour l'affichage et à la cadence `day` pour l'historique.

### 6.4 Commandes du joueur

L'interface ne modifie la simulation que par des fonctions nommées.
- **Existantes :** `_change_tax`, `_change_budget`, `_take_loan`, `_place_service`, `_remove_building`, `_set_tool`.
- **Nouvelle :** `apply_policy(fx)`, qui reçoit les effets des décisions aujourd'hui écrits par `missions.gd:772-784`.

Chaque commande passe par le grand livre si elle coûte, et publie un événement.

---

## 7. Fiches des modules consolidés et nouveaux

### 7.1 `registry.gd` (nouveau)

| Élément | Définition |
|---|---|
| Responsabilité | Attribuer des identifiants entiers stables, jamais réutilisés, par catégorie (bâtiment, ménage, personne, entreprise) |
| Données | `next_id: Dictionary` (catégorie → prochain identifiant), sauvegardé |
| Méthodes | `new_id(kind) -> int` ; `remap(kind, old_id) -> int` (chargement d'une ancienne sauvegarde uniquement) ; `save_data()` / `load_data()` |
| Dépendances | aucune |
| Utilisateurs | `city_build` (création de bâtiment), `households.add`, `citizens` (agents), `economy.ensure` |
| Limites | Ne stocke pas les entités, seulement les compteurs. Les tableaux compacts de `households` et `citizens` restent indexés par position. Ils gagnent une colonne `id` et une table `id → indice`, mise à jour par `remove` (`households.gd:143`), qui échange déjà avec le dernier. |

### 7.2 `ledger.gd` (nouveau)

| Élément | Définition |
|---|---|
| Responsabilité | Seul point d'écriture de la caisse ; historique par catégorie |
| Données | `balance` ; `month: Dictionary` (catégorie → montant) ; `history` (12 derniers mois) ; catégories : impôts ménages, impôts entreprises, services, aides sociales, secours, travaux, emprunts, récompenses, sinistres |
| Méthodes | `post(category, amount, cause_id) -> bool` (refuse une dépense si le solde ne la couvre pas, comme `_pay` aujourd'hui) ; `close_month()` ; `report(months)` ; `save_data()` / `load_data()` |
| Dépendances | `events` (publie `"budget"` à la clôture) |
| Utilisateurs | `_pay` (`game_scene.gd:562`, devient une enveloppe) ; `dispatch._theft_loss` (`dispatch.gd:434`) ; `missions` (récompenses) ; `citizens` (aides, `households.gd:25-28`) ; `_month_update` (`city_life.gd:223`) |
| Limites | Ne calcule ni impôt ni aide : il enregistre ce que les règles lui transmettent. `game._money` reste lisible, mais n'est écrit que par le grand livre. |

### 7.3 `demography.gd` (nouveau)

| Élément | Définition |
|---|---|
| Responsabilité | Naissances, décès, vieillissement et passages de classe d'âge (enfant → actif → retraité), formation et séparation de ménages |
| Données | Paramètres : taux par classe d'âge (paramètres initiaux, sources à citer en phase 5) ; compteurs du mois |
| Méthodes | `on_day()` (part quotidienne des tirages mensuels, pour lisser) ; `on_month()` ; `age_people(days)` |
| Dépendances | `households`, `citizens` (création et retrait de personnes par leurs fonctions), `registry`, `events`, `sim_clock` |
| Utilisateurs | horloge (abonné `day` et `month`) ; interface (compteurs) |
| Limites | Ne gère ni les arrivées ni les départs migratoires, qui restent à `citizens.consider_move` (`citizens.gd:347`) et aux règles d'attractivité. Ne touche aucun total directement (D3). |
| Donnée nouvelle requise | Âge en jours, ou date de naissance, par personne : aujourd'hui `_age` ne distingue que 3 classes (`citizens.gd`, `PackedByteArray`). Conception détaillée en phase 5.1. |

### 7.4 `sim_clock.gd` (nouveau)

Voir §6.1.

### 7.5 `city_life.gd` (consolidé)

| Élément | Définition |
|---|---|
| Responsabilité ajoutée | Seul écrivain de l'état des bâtiments (`hp`, `occ`, `sat`) ; indicateurs dérivés et historique ; effets des politiques |
| Méthodes conservées | `_hurt` (`city_life.gd:699`), `_daily_wear` (`city_life.gd:714`), `_fire_destroy` (`city_life.gd:746`), `_compute_stats` (`city_life.gd:8`), `_fx_sat` (`city_life.gd:1273`) |
| Méthodes nouvelles | `set_occupancy(id, occ, cause)` ; `damage(id, amount, cause)` (enveloppe de `_hurt` publiant un événement) ; `nudge_sat(id, delta, cause)` ; `apply_policy(fx)` ; `record_day()` |
| Méthode retirée en fin de transition | `_degrade` (`city_life.gd:176`) : ses effets (abandon, démolition) découlent de `hp` et de `occ` (D2) |
| Limites | Ne modifie ni ménages ni personnes. Un abandon publie `"abandon"` ; `citizens` relogera les habitants à son tour. Cela remplace l'appel direct de `_evict` (`city_build.gd:810`). |

### 7.6 `citizens.gd` + `households.gd` (consolidés)

| Élément | Définition |
|---|---|
| Responsabilité | Source unique de la population (D3) : personnes et ménages, logement, emploi, revenus, loyers, déplacements |
| Changements | Colonne `id` stable pour les ménages et les personnes. Ménages pondérés (`weight ≥ 1`) au-delà de 10 000 agents, en remplacement des groupes anonymes (`grp_total`, `citizens.gd:61`). Revenu salarial lu depuis l'employeur, et non plus `PROFILES[p].wage` (ECO-10). Aides versées par `ledger.post`. |
| Interfaces publiques conservées | `total()`, `home_count(id)`, `workers_at(id)`, `evict(id)`, `consider_move(h)`, `on_day()`, `save_data` / `load_data` |
| Limites | N'écrit plus `_residents` (`citizens.gd:359`). Ne modifie aucun bâtiment. |

### 7.7 `economy.gd` (consolidé)

| Élément | Définition |
|---|---|
| Changements | Postes individuels : `b.ew` devient une liste d'identifiants de personnes, ou une table `poste → titulaire` (choix en phase 5.2). Salaire unique `WAGE` (`economy.gd:26`), versé par l'entreprise et reçu par le ménage. Après une faillite, le bâtiment devient vacant (`occ`) et un repreneur n'apparaît qu'après un délai et selon la demande, au lieu d'immédiatement (`economy.gd:236-240`, ECO-04). |
| Limites | N'appelle plus `game._degrade` ; publie `"faillite"` avec les identifiants. |

### 7.8 `dispatch.gd` (consolidé)

| Élément | Définition |
|---|---|
| Changements | `dispatch.gd:404` → `city_life.damage(id, …)`. `dispatch.gd:439` → `ledger.post("sinistres", …)`. `dispatch.gd:442` → `city_life.nudge_sat`. Accidents tirés sur l'instantané du trafic (§5.3). |
| Limites | `_q_relief` (`dispatch.gd:449`) reste sa propriété, mais est exposé en lecture seule à `city_life` pour le calcul de la délinquance. |

### 7.9 `events.gd` (consolidé en bus)

| Élément | Définition |
|---|---|
| Responsabilité | Recevoir, numéroter, diffuser et archiver les événements de simulation |
| Données | `entries` (`events.gd:49`) élargies au format §5.2 ; compteurs `week`, `month`, `total` conservés |
| Méthodes | `post` (`events.gd:74`, compatible) ; `emit_record(rec) -> int` (nouveau, renvoie l'identifiant pour `cause`) ; `begin_batch` / `end_batch` conservés |
| Abonnés | `missions` (journal), `city_life` (indicateurs, réactions), `citizens` (abandon, faillite), interface (alertes) |
| Limites | Ne prend aucune décision métier. Les abonnés traitent les événements après le traitement en cours (file vidée en fin de cadence), pour éviter les réactions en cascade dans la même pile d'appels. |

### 7.10 Modules de présentation

`game_ui`, `gestion`, `missions`, `diagnostics`, `tutorial`, `ui_fx`, `flanerie`, `peds`, `weather` (affichage), `fleet` (affichage) :
- Lecture libre de l'état.
- Écriture par les commandes du §6.4 uniquement.
- Exception tolérée : `diagnostics` peut écrire pour ses mesures (`diagnostics.gd:360`, argent illimité), à condition que ce soit hors partie normale et signalé.
- `gestion._hist` (`gestion.gd:43`) devient une lecture de l'historique tenu par `city_life`. La sauvegarde garde la clé `hist` pour la compatibilité.

---

## 8. Sauvegarde fiable (principes ; détail en phase 7)

1. **Écriture atomique.** Écrire dans `ville_N.json.tmp`, relire et contrôler, puis renommer. Cela remplace l'écriture directe (`game_scene.gd:791-795`, A8). Une copie `ville_N.json.bak` de la version précédente est conservée.
2. **Version 11** : identifiants stables, compteurs du registre, grand livre, horloge, `occ` et `hp` sans `bad`, ménages pondérés.
3. **Chaîne de migrations** `_migrate_vN_to_vN+1(data)` (nouveau), appliquées dans l'ordre depuis la version lue (aujourd'hui, test `version > SAVE_VERSION`, `game_scene.gd:844`).
   - **v10 → v11** :
     - attribuer des identifiants ;
     - convertir `bad` en `hp` et `occ`, par exemple `bad ≥ 3` → `occ = abandonné` (règle exacte en phase 7) ;
     - convertir `_residents` en ménages pondérés ;
     - initialiser le grand livre avec le solde.
4. **Validation au chargement** : `_save_problem` (révision 17) est étendu aux références (`home`, `work`, incidents) ; une référence invalide est mise à −1 et signalée, sans planter.
5. **Sens unique.** Une sauvegarde v11 ne sera pas lisible par la révision 17. C'est le point de décision P4-D2.

---

## 9. Indicateurs fiables et traçabilité

- Chaque indicateur affiché a **une formule écrite** et **une source**, en phase 5 pour chaque dimension. Exemple : population = Σ (taille × poids) des ménages.
- Les indicateurs sont recalculés au `tick` et historisés chaque jour (`record_day`). L'historique est sauvegardé.
- **« Pourquoi ? »** : l'interface remonte la chaîne `cause` des événements (§5.2). Exemple : « −3 % de moral : 2 faillites dans le quartier → 24 emplois perdus ».
- **Contrôles automatiques** (phase 8) :
  - aucun total écrit ailleurs que dans `_compute_stats` ;
  - Σ des écritures du grand livre = variation du solde ;
  - population = Σ ménages après chaque jour et après rechargement.

---

## 10. Performances (principes ; mesures en phase 7)

| Niveau | Calculs | Cadence | Plafond |
|---|---|---|---|
| Individuel | Personnes (≤ 10 000 agents) : trajets, activités | Par image, en 8 lots (`citizens.BATCHES`, `citizens.gd:31`) | 10 000 agents (`INDIV_MAX`, `citizens.gd:28`) |
| Ménage | Revenus, loyers, déménagements, démographie | Jour, lissé sur les lots | Ménages réels + ménages pondérés |
| Quartier (64 quartiers de 8 × 8 cases, `Q_SIZE`, `city_data.gd:529`) | Chômage, délinquance, cohésion | Heure simulée | 64 |
| Ville | Indicateurs, budget, élections | Tick, jour, mois | — |
| Trafic | Véhicules | Tâche de fond (`city_sim.gd:309`) | 6 000 (`city_life.gd:875`) |

**Budgets de temps par image**, en cible initiale à mesurer sur le PC du propriétaire :
- simulation hors trafic ≤ 4 ms ;
- jour ≤ 15 ms, réparti sur 2 images au plus ;
- mois ≤ 20 ms.

Référence actuelle (test_audit, révision 17, machine de test sans carte graphique) : `_end_of_day` 12,5 ms ; `_end_of_month` 3,6 ms ; Gestion `_refresh` 26,0 ms.

---

## 11. Transition sans rupture

L'architecture s'atteint par étapes réversibles, chacune testée. L'ordre définitif sera fixé en phase 9.

```mermaid
flowchart LR
  A[C5 horloge et ordre fixe] --> B[C1 registre et identifiants]
  B --> C[C4 grand livre]
  B --> D[C2 état des bâtiments D2]
  B --> E[C3 ménages source unique D3]
  E --> F[démographie]
  D --> G[migration v10 → v11]
  C --> G
  E --> G
  A --> H[C6 instantané du trafic]
  A --> I[C7 politiques hors interface + bus d'événements]
```

Pendant chaque étape :
- les anciennes fonctions restent en place comme enveloppes ;
- l'interface continue de lire les mêmes noms ;
- les tests existants (9 tests de simulation, test_input, test_ui) doivent rester verts.

---

## 12. Points de décision pour le propriétaire

**Décidé le 9 décembre 2026 : recommandations retenues pour P4-D1 à P4-D4.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P4-D1** | Cadence des effets urbains | A : une passe par seconde réelle (actuel) ; B : une passe par heure simulée | **B** : résultats indépendants de la vitesse ; coût à vérifier en phase 7 |
| **P4-D2** | Sauvegardes v11 lisibles par l'ancienne version ? | A : non (sens unique, avec copie `.bak` de l'ancienne sauvegarde) ; B : double écriture v10 + v11 | **A** : B double le coût et maintient `bad` ; les anciennes sauvegardes restent lisibles par la nouvelle version |
| **P4-D3** | Rattrapage à vitesse élevée | A : traiter tous les jours écoulés, même au prix d'un à-coup ; B : plafonner à 4 jours par image et ralentir | **B** : fluidité et résultats identiques à toute vitesse |
| **P4-D4** | Format de `_bld` | A : dictionnaire conservé, avec schéma, accesseurs et un écrivain par clé ; B : classe typée | **A** : 9 lecteurs, compatibilité des sauvegardes ; B reste possible plus tard |

---

## 13. Limites

- Les noms des fonctions nouvelles sont indicatifs ; ils seront fixés en phase 5 avec les règles détaillées.
- Les cadences et budgets de temps sont des **paramètres initiaux** : aucun n'a été mesuré dans cette phase, ni sur la carte graphique du propriétaire.
- La conception détaillée de chaque dimension (âge exact, postes, logements, aides, etc.) relève de la phase 5. Ce document fixe seulement où chaque règle vivra et qui écrit quoi.
