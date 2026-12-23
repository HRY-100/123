# CITÉ — Phase 7.1 : sauvegardes et migrations

Rédigé le 10 décembre 2026. Base : révision 17 (`CITE-gestion-etat.zip`, format de sauvegarde 10), architecture validée (phase 4, §8), sections L des dimensions 5.1 à 5.8, matrice d'interactions (phase 6), modèle de temps du 10 décembre.

Notation : `fichier.gd:ligne` = vérifié dans la révision 17 ; (nouveau) = à créer ; [PI] = valeur initiale proposée, à calibrer ; [DÉC] = point de décision (§12) ; MESURÉ = relevé sur un fichier ou un journal réel ; DÉDUIT = calculé à partir de mesures.

**Aucun fichier source ni aucune sauvegarde n'a été modifié.** Les trois sauvegardes de test présentes sur la machine de travail ont seulement été lues. **Aucun test n'a été exécuté pour cette phase** : les tests du §11 sont proposés.

---

## 1. État actuel (révision 17)

| Élément | Constat | Source |
|---|---|---|
| Format | Un dictionnaire JSON par emplacement, `user://ville_<n>.json`, plus une vignette PNG | `game_scene.gd:725-732` |
| Emplacements | 3 ; l'ancien fichier unique `user://ville.json` est lu comme emplacement 1 | `game_ui.gd:5`, `city_data.gd:72`, `game_scene.gd:834` |
| Version | `SAVE_VERSION := 10` ; un fichier plus récent est refusé ; un fichier plus ancien est complété par des valeurs par défaut, clé par clé | `city_data.gd:71`, `game_scene.gd:843-846` |
| Écriture | Ouverture directe du fichier final en écriture, puis `store_string` | `game_scene.gd:791-795` |
| Contrôle avant chargement | `_save_problem` : champs obligatoires, types, bâtiments dans la carte, finances, caméra. La ville en cours n'est effacée qu'après ce contrôle | `game_scene.gd:803-829`, appel l. 847 |
| Identifiants | Les bâtiments reçoivent de nouveaux ids au chargement (`_next_id = 1`) ; les références passent par le rang dans la liste (`index_of` / `ids`) | `game_scene.gd:759-761, 905-910` |
| Habitants | Tableaux en base64 (`home`, `age`, `job`, `start`, `hh`, `hh_home`, `hh_prof`, `work`) | `citizens.gd:1080-1100` |
| Contrôle des habitants | Une seule incohérence (rang hors liste, ménage plein, logement différent de celui du ménage) fait **tout** recréer d'après la population | `citizens.gd:1116-1129`, `game_scene.gd:963-966` |
| Incidents | Incidents ouverts sauvegardés avec leur âge ; véhicules non sauvegardés, renvoyés au chargement | `dispatch.gd:563-588, 610-640` |
| Lignes de bus | Arrêts et couleur seulement | `fleet.gd:765-779` |
| Journal, entreprises (état d'exécution) | Vidés au chargement (`_ev.reset()`, `_economy.reset()`) ; les entreprises voyagent avec le bâtiment (`et`, `ea`, `ec`) | `game_scene.gd:959-961`, `economy.gd:244-250` |
| Hasard | Générateurs de la simulation à graine fixe à la création (`citizens` 2027, `economy` 4021, `dispatch` 9090), générateur partagé de `city_life` non resemé ; **aucun état de générateur n'est sauvegardé** ; les missions utilisent le générateur global (`randi()`) | `citizens.gd:123`, `economy.gd:54`, `dispatch.gd:51`, `bench_scene.gd:234`, `missions.gd:431-434, 560, 740` |
| Date de sauvegarde | Heure locale du système, sans fuseau (`Time.get_datetime_string_from_system(false, true)`) | `game_scene.gd:788` |
| Aperçu de l'écran des emplacements | `_slot_meta` relit et analyse **tout** le fichier pour afficher nom, carte, population et date | `game_scene.gd:744-755` |
| Sauvegarde automatique | Aucune (aucune occurrence de « autosave » ni de notification de fenêtre dans le projet) | recherche dans les 22 371 lignes |

**Mesures sur fichiers réels** (sauvegardes produites par les tests de la phase 2, lues sans modification) :

| Fichier | Bâtiments | Agents | Taille | Part des bâtiments | Part des habitants |
|---|---|---|---|---|---|
| `ville_8.json` | 1 391 | 4 213 | 454 Ko | 369 Ko (265 o par bâtiment) | 113 Ko (27 o par agent) |
| `ville_7.json` | 1 200 | 0 | 294 Ko | 312 Ko | — |
| `ville_3.json` | 38 | 0 | 38 Ko | 10 Ko | — |

Chaque grille 64 × 64 (route, zone, densité, sens uniques, ronds-points) occupe 5,5 Ko en base64. MESURÉ.

Deux défauts observés dans ces fichiers :
- `ville_7.json` porte `"version": 10.0` (flottant) : le JSON ne distingue pas entiers et flottants. Le chargement s'en sort grâce à `int(...)` (`game_scene.gd:843`). MESURÉ.
- Les couleurs sont écrites `0.800000011920929` : un flottant 32 bits converti en 64 bits. 18 caractères par composante, soit environ 60 o par bâtiment perdus sur 265. MESURÉ.

---

## 2. Classement des données

### 2.1 Persistantes (sauvegardées)

Ce qui ne peut pas être reconstruit sans perdre de l'information ou changer le cours de la partie.

| Famille | Révision 17 | Ajouts v11 (dimension) |
|---|---|---|
| Carte | `map`, `seed`, grilles `road`, `zone`, `zdens`, `oneway`, `rbt` | — |
| Bâtiments | type, position, taille, étages, couleur, niveau, `bad`, feu, chantier, densité, rénovation, `up`, `sat`, `hp`, `soot`, entreprise (`et`, `ea`, `ec`), `soc` | `bid` stable, `occ`, `vacant_since`, `condemned_on` (5.3) ; **`bad` retiré** |
| Personnes | rang du logement, tranche d'âge, emploi, `start`, ménage, lieu de travail | `pid`, `birth`, `sex`, `status`, `hurt_until`, `unemp_since`, `leave_fail` (5.1) ; `skill`, `post_level`, `hired_on` (5.2) ; `edu`, `sante`, `school_iid` (5.4) ; `mode`, `pmr` (5.5) ; préférences, adhésion, liens (6 au plus), 7 dimensions de satisfaction (5.6) |
| Ménages | logement, profil | `hid`, `weight`, `formed` (5.1) ; `savings`, `debt`, `arrears_m` (5.2) ; `unit_type`, `lease_rent`, `lease_day`, `housing_state`, `state_since`, `arrears` (5.3) ; `cars` (5.5) ; droits ouverts (5.4) |
| Entreprises | dans le bâtiment | section `economy` : `fid`, `bld`, type, ouverture, état, trésorerie, activité, postes par niveau, stocks, prix (5.2) ; commandes de livraison (5.5) |
| Institutions | — | effectif, file d'attente, qualité (5.4) ; pannes de réseau en cours |
| Mobilité | lignes (arrêts, couleur) | `buses`, `fare` par ligne (5.5) |
| Environnement | `weather.state` | champ d'air, calque des sols, qualité des plans d'eau, état climatique (5.7) |
| Vie sociale | `mood` | plaintes, tensions, événements sociaux en cours (5.6) |
| Gouvernance | `money`, `tax`, `budget`, `loans`, `milestone`, `contracts`, `dbonus`, missions et journal des missions, historique Gestion | grand livre par sections, engagements et tranches, politiques actives, dossiers administratifs, opinion par groupe et quartier, partis, candidat du joueur, promesses, calendrier et historique électoral, crises, tutelle (5.8) |
| Incidents | incidents ouverts | `wait` (5.4) |
| Temps | `time`, `month` | calendrier (début du mois courant, §8), date réelle de sauvegarde en temps universel (rattrapage d'absence) |
| Moteur (nouveau) | — | compteurs du registre (`registry.gd`), états des générateurs aléatoires (§5.4), file des événements à livrer le lendemain (§5.5), drapeau de rattrapage en cours |

### 2.2 Temporaires (jamais sauvegardées)

Elles n'ont de sens que pendant l'exécution.

- Véhicules en circulation, piétons, positions et états de trajet des agents (`citizens` recrée les trajets, `dispatch` renvoie les secours ; déjà le cas, `dispatch.gd:561-562`).
- Ancrages visuels : grues, épaves en cours d'animation (recréées depuis les incidents, `dispatch.gd:639-640`), maillages, morceaux de carte (`_chunks`), aperçu, historique d'annulation (`_undo`, vidé l. 862).
- Mesures de performance (`_prof_add`), paramètres d'affichage (fichiers `parametres.cfg` et `quality.cfg`, qui relèvent du joueur et non de la ville).
- Statistiques du jour en cours (trajets, stationnement), remises à zéro au premier jour.

### 2.3 Recalculables (non sauvegardées, reconstruites au chargement)

Elles se déduisent des données persistantes. Les sauvegarder créerait deux sources de vérité.

| Donnée | Reconstruite par |
|---|---|
| Couvertures, valeur foncière, délinquance, maladie, bruit, satisfaction des bâtiments à l'instant T | `_compute_effects` (`game_scene.gd:974`) |
| Revenus et loyers du jour des ménages, agrégats par profil, médianes | `hh.compute` (`citizens.gd:1150`) |
| Habitants en groupes (révision 17) | depuis `residents` (`citizens.gd:14`) ; en v11, remplacés par les ménages pondérés, qui sont, eux, persistants |
| Effectifs des entreprises (`staff`, `held_w`) | depuis les personnes (5.2 L) |
| Groupes de logements, occupation pondérée, tension, qualité | 5.3 L |
| Carte d'accès aux services | 5.4 |
| Graphe routier, itinéraires, instantané de trafic | `_on_roads_changed` (`game_scene.gd:973`) |
| Indicateurs affichés du jour | `_compute_stats` (l. 977) |

**Règle v11 :** toute donnée qui figure dans le §2.3 et qui serait trouvée dans un fichier est ignorée au chargement. Elle n'est jamais une source.

---

## 3. Identifiants

### 3.1 Constat

Les ids de bâtiment sont recréés à chaque chargement (`game_scene.gd:905-910`). Les agents et les ménages n'ont pas d'identifiant : ils sont désignés par leur indice dans des tableaux compactés, et une suppression déplace les indices. Les références d'une session à l'autre passent donc par le rang dans la liste sauvegardée. Cela fonctionne aujourd'hui (`test_etat` 11/11 à la révision 17), mais ne permet ni un journal d'événements rejouable, ni des liens entre personnes, ni des chaînes `cause` qui survivent à un rechargement.

### 3.2 Règles v11 (architecture §8, `registry.gd`)

- **Un identifiant par entité, jamais réutilisé dans une partie** : `bid` (bâtiment), `pid` (personne), `hid` (ménage), `fid` (entreprise), `iid` (institution), `lid` (ligne), `inc` (incident), `pol` (politique), `case` (dossier), `party` (parti), `evt` (événement du journal).
- Entier positif sur 32 bits. Le compteur de chaque type est sauvegardé (`registry.counters`).
  - Plafond pratique : 2^31 identifiants par type.
  - Ordre de grandeur : à 10 000 personnes avec un renouvellement complet tous les 50 ans de vie (5 h de jeu), une partie de 1 000 heures crée environ 2 millions de `pid`, très loin du plafond. DÉDUIT.
- **Les ids sont sauvegardés tels quels.** Le chargement d'une sauvegarde v11 ne renumérote rien.
- `registry.remap(kind, old)` (architecture §8) ne sert qu'à la migration depuis v10 : rang de l'ancienne liste → nouvel id.
- Les tableaux compactés de `citizens` restent la structure de calcul : la v11 ajoute une table `pid → indice`, mise à jour à chaque suppression.

---

## 4. Références entre entités

### 4.1 Inventaire

| De | Vers | Champ | Révision 17 | Contrôle v11 au chargement |
|---|---|---|---|---|
| Personne | Ménage | `hh` | indice | le ménage existe et contient la personne |
| Personne | Bâtiment (travail, école) | `work`, `school_iid` | rang | l'entreprise ou l'institution existe et est ouverte, sinon −1 et chômage ou déscolarisation signalés |
| Personne | Personne | liens (6 au plus) | — | les deux personnes existent ; le lien est réciproque, sinon retiré |
| Ménage | Bâtiment | `home` | rang | le bâtiment existe, est résidentiel et non condamné, sinon état « Hébergé » et recherche au premier jour (5.3) |
| Entreprise | Bâtiment | `bld` | implicite | le bâtiment existe et est un local d'emploi, sinon l'entreprise est fermée (événement `fermeture`, cause « migration ») |
| Institution | Bâtiment | `bld` | — | idem, sans fermeture : l'institution est retirée et signalée |
| Incident | Bâtiment ou case | `b`, `c` | rang | déjà contrôlé (`dispatch.gd:620-623`) |
| Ligne de bus | Cases d'arrêt | `stops` | cases | la case est une route, sinon l'arrêt est retiré |
| Mission | Case | `dx`, `dz` | cases | dans la carte |
| Politique, dossier, engagement | Bâtiment, quartier, ménage | selon le type | — | la cible existe, sinon la politique est suspendue et signalée |
| Événement du journal | Entités | `ids`, `cause` | — | jamais bloquant : un id disparu reste affiché comme « disparu » |
| Écriture du grand livre | Entité | `src` | — | information seulement |

### 4.2 Règle de réparation (remplace le « tout ou rien » actuel)

Aujourd'hui, une seule référence incohérente fait recréer toute la population (`citizens.gd:1116-1129`). En v11, ce comportement est remplacé par une réparation référence par référence :
1. une référence invalide est remise à −1 (ou l'entité dépendante passe dans l'état de repli indiqué au tableau) ;
2. chaque réparation est comptée dans un **rapport de chargement** (nouveau), affiché dans le journal (« 3 personnes sans emploi après chargement : lieu de travail introuvable ») et écrit dans la console ;
3. si plus de 5 % des personnes ont dû être réparées [PI], le joueur est prévenu et peut annuler. La ville en cours n'a pas encore été effacée : le contrôle se fait avant, comme `_save_problem` aujourd'hui.

L'ancien repli « recréer d'après la population » n'est conservé que pour les versions 1 à 5, qui n'ont pas de ménages.

---

## 5. Risques de corruption et parades

| N° | Risque | Constat | Parade v11 |
|---|---|---|---|
| S1 | Arrêt brutal pendant l'écriture | Écriture directe dans le fichier final (`game_scene.gd:791`, A8) | Écriture atomique (§6.2) : fichier `.tmp`, relecture et contrôle, copie de l'ancien en `.bak`, renommage |
| S2 | Disque plein ou fichier verrouillé | `FileAccess.open` nul → message, mais un fichier partiellement écrit n'est pas détecté | Le contrôle du `.tmp` (taille, analyse JSON, empreinte) échoue → l'emplacement d'origine reste intact, message explicite |
| S3 | Une référence cassée efface toute la population | `citizens.gd:1116-1129` | Réparation référence par référence (§4.2) |
| S4 | Entiers transformés en flottants | `"version": 10.0` observé ; un entier au-delà de 2^53 perdrait sa précision | Tous les entiers volumineux en tableaux binaires base64 (comme aujourd'hui pour les personnes) ; conversions explicites `int()` à la lecture ; ids sur 32 bits |
| S5 | Rechargement qui change le cours de la partie | États des générateurs aléatoires non sauvegardés ; générateur global non semé dans les missions | Générateurs par système, semés depuis la graine de la partie, états sauvegardés (§5.4) [DÉC P7-D3] |
| S6 | Sauvegarde au milieu d'une chaîne d'événements | Avec la règle P6-D2, des événements attendent leur livraison au lendemain | Sauvegarde exécutée entre deux étapes de l'horloge, jamais pendant ; la file du lendemain est sauvegardée (§5.5) |
| S7 | Migration qui échoue à mi-chemin | Aucune chaîne explicite aujourd'hui | Migration en mémoire sur une copie du dictionnaire ; le fichier v10 d'origine n'est jamais réécrit (§7.4) |
| S8 | Horloge système modifiée (rattrapage d'absence) | — | Durée d'absence bornée entre 0 et 30 jours ; une date future ou passée de plus d'un an est ignorée, avec un message |
| S9 | Fichier modifié à la main ou endommagé | `_save_problem` contrôle les types et la carte | Empreinte du contenu dans l'en-tête (§6.1) : si elle ne correspond pas, le joueur est prévenu, et le chargement reste possible s'il le confirme |
| S10 | Ville sans agents : erreurs dans la console | `Marshalls.raw_to_base64` sur un tableau vide (A11, `citizens.gd:1093`) | Les tableaux vides sont écrits `""` sans appel à `Marshalls` |
| S11 | Analyse complète de chaque fichier pour l'écran des emplacements | `_slot_meta`, `game_scene.gd:751` | Bloc `meta` court en tête de fichier, lu seul (§6.1) |
| S12 | Suppression d'un emplacement sans retour | Confirmation en deux temps (`game_ui.gd:607-618`), suppression définitive | Inchangé (choix du joueur confirmé) ; le `.bak` est supprimé avec l'emplacement |

### 5.4 Générateurs aléatoires

- Un générateur par système de la simulation : démographie, économie, logement, services, mobilité, social, environnement, climat, gouvernance, secours, missions.
- La graine de chaque générateur est dérivée de la graine de la partie et du nom du système. Les états (`RandomNumberGenerator.state`, entier sur 64 bits) sont sauvegardés en texte, pour éviter la perte de précision du JSON.
- Les générateurs de rendu (`city_build.gd:865-935`, déjà isolés par sauvegarde et restauration d'état), du terrain (graine de carte) et des piétons restent hors sauvegarde. Ils ne changent pas le cours de la partie.
- Le générateur global (`randi()`, `missions.gd:431-434, 560, 740, 832`) n'est plus utilisé par la simulation.
- Le générateur partagé `_rng` de `bench_scene.gd:234` sert à la fois au rendu et à `city_life`. Les tirages de `city_life` passent sur leur propre générateur.

Effet : avec la même graine, la même suite d'actions et une sauvegarde suivie d'un rechargement à n'importe quel jour, la partie suit exactement le même cours. Ce sont les tests T-INT-06 et T-INT-09 de la phase 6. Le trafic, qui tourne dans un fil séparé (`city_sim.gd:309`), n'entre dans la simulation que par l'instantané quotidien (P4). Il n'a donc pas besoin d'être sauvegardé.

### 5.5 Sauvegarde et horloge

- Une demande de sauvegarde (bouton, automatique, fermeture) est notée, puis exécutée après l'étape d'horloge en cours. L'état sauvegardé est donc toujours « entre deux étapes ».
- Sont sauvegardés : la file des événements à livrer le lendemain (règle P6-D2), le jour courant, l'étape suivante à exécuter.
- Au chargement, l'horloge reprend à cette étape. Un jour commencé n'est ni sauté ni rejoué.

---

## 6. Format v11

### 6.1 Structure du fichier

Le fichier reste en JSON lisible, pour la continuité avec les versions 1 à 10 et pour pouvoir être inspecté. Les tableaux volumineux restent en base64, comme aujourd'hui.

```
{
  "meta":    { "format": 11, "game": "<révision>", "name", "map", "pop", "date_jeu",
               "saved_unix", "saved_local", "hash" },
  "clock":   { "time", "day", "month_index", "month_start_day", "step", "catching_up" },
  "registry":{ "counters": {...}, "rng": {"demo": "<état>", ...} },
  "map":     { "type", "seed", "road", "zone", "zdens", "oneway", "rbt" },
  "buildings": [ ... ],            // un objet court par bâtiment, avec "bid"
  "people":  { tableaux base64 par champ, dont "pid" },
  "households": { tableaux base64 par champ, dont "hid", "weight" },
  "economy": { "firms": [...], "month": {...} },
  "institutions": [...],
  "mobility": { "lines": [...], "deliveries": [...] },
  "environment": { "air", "soil", "water": {...}, "climate": {...} },
  "social":  { "complaints": [...], "tensions": [...], "events": [...] },
  "governance": { "ledger": {...}, "commitments": [...], "policies": [...], "cases": [...],
                  "opinion": "<base64>", "parties": [...], "elections": {...},
                  "crisis": {...}, "tutelle": {...}, "missions": {...} },
  "dispatch": { "totals", "last", "open" },
  "bus":     { "next_day": [...] },
  "ui":      { "camera": [...] }
}
```

- `meta` est écrit **en premier**. L'écran des emplacements lit seulement les 4 premiers Ko du fichier (S11). Si `meta` n'y est pas (versions 1 à 10), il garde la lecture complète d'aujourd'hui.
- `hash` est une empreinte SHA-256 du reste du contenu (`HashingContext` de Godot), utilisée par S9.
- Couleurs : 3 octets en hexadécimal (`"cccccc"`) au lieu de 3 flottants. C'est environ 50 o de moins par bâtiment (S4, §1).
- Les clés courtes actuelles des bâtiments (`k`, `x`, `z`, …) sont conservées : le code de lecture existant (`game_scene.gd:907-932`) reste la base.

### 6.2 Écriture atomique (architecture §8.1)

1. Construire le dictionnaire, puis le texte JSON.
2. Écrire `ville_N.json.tmp`, puis fermer le fichier.
3. Relire `.tmp` : analyse JSON, `meta.format` == 11, empreinte correcte, nombre de bâtiments et de personnes égal à celui de la mémoire.
4. Si `ville_N.json` existe, le renommer en `ville_N.json.bak`, en remplaçant le `.bak` précédent.
5. Renommer `.tmp` en `ville_N.json` (`DirAccess.rename`).
6. Vignette en dernier : une vignette manquante n'invalide jamais une sauvegarde.

Au démarrage, un `.tmp` orphelin (arrêt entre 2 et 5) est supprimé. Si `ville_N.json` manque alors que `.bak` existe, le `.bak` est proposé au chargement.

### 6.3 Taille prévue (DÉDUIT, à mesurer)

Base de calcul : 265 o par bâtiment et 27 o par agent mesurés en v10 (§1), puis ajout des champs v11 en binaire base64 (× 1,33).

| Partie | 10 000 personnes, 2 000 bâtiments |
|---|---|
| Personnes (environ 80 o bruts par personne, liens compris) | ≈ 1,05 Mo |
| Ménages (environ 4 000 × 45 o) | ≈ 0,24 Mo |
| Bâtiments (2 000 × environ 230 o) | ≈ 0,46 Mo |
| Grilles de carte (5) et d'environnement (air, sols, bruit : 3 × 4 096 × 4 o) | ≈ 0,09 Mo |
| Entreprises, institutions, gouvernance, historiques bornés | ≈ 0,15 Mo [PI] |
| **Total** | **≈ 2 Mo**, contre 0,45 Mo pour `ville_8.json` |

Cette taille est sans risque pour le disque. Le coût d'écriture et de lecture est traité dans `07_02_PERFORMANCES.md` (§8). Aucune compression n'est proposée tant que la mesure ne montre pas de problème.

### 6.4 Unités monétaires (manque M4 de la phase 6)

- Le grand livre et la caisse sont tenus en **unités de jeu**, comme `_money` aujourd'hui.
- Les flux calculés en euros réels à l'échelle des ménages (recettes des bus, aides municipales, loyers du logement social reversés, impôt foncier répercuté) sont convertis par **un seul facteur**, `ECHELLE_EUROS`, égal à `ECHELLE_SOCIALE` = 0,002 (P5.4-D1), appliqué par `ledger.gd` au moment de l'écriture et nulle part ailleurs.
- Les flux déjà calculés en unités de jeu (impôt par bâtiment, `city_life.gd:123-124` ; entretien, `city_life.gd:114`) ne sont pas convertis.
- Le facteur en vigueur est écrit dans `meta`. Si un calibrage ultérieur le change, le chargement convertit les montants en euros réels sauvegardés (épargne, dettes, impayés des ménages restent en euros) et laisse inchangés les montants en unités de jeu.

---

## 7. Migrations

### 7.1 Principe

- Une fonction par saut de version, `_migrate_vN_to_vN1(data) -> Dictionary` (nouveau, `save_migrations.gd`), appliquées dans l'ordre depuis la version lue jusqu'à 11.
- Les migrations travaillent sur le **dictionnaire** lu, avant toute construction d'objets du jeu. Le chargeur v11 ne connaît donc qu'un seul format.
- Chaque migration est **pure** et **reproductible** : même fichier d'entrée, même résultat. Les tirages utilisent un générateur semé par la graine de la carte et le numéro de migration.
- Chaque migration écrit des lignes dans le **rapport de migration** (nouveau), affiché une fois au chargement et conservé dans le journal de la ville.

### 7.2 Versions 1 à 10 (existantes, rendues explicites)

Aujourd'hui, les valeurs par défaut sont dispersées dans `_load` (`game_scene.gd:832-985`). Elles sont regroupées sans changer leur effet.

| Saut | Valeurs par défaut actuelles (révision 17) |
|---|---|
| 1 → 2 | Carte « plaine », graine 1234 (`game_scene.gd:868-869`) |
| → 5 | Densité « Ville » si `zdens` est absent (l. 882-884) |
| 5 → 6 | Habitants recréés d'après la population (l. 963-966) |
| 6 → 7 | Entreprises créées au premier jour si `et` est absent (`economy.load_building`) |
| 7 → 8 | Lieux de travail attribués au fil du jeu si `work` est absent (`citizens.gd:1133-1142`) |
| 8 → 9 | Sens uniques et ronds-points vides (l. 885-889) |
| 9 → 10 | `grace` = jour courant + `NET_GRACE_DAYS` (l. 970-972) |
| tous | Services absents du budget à 100 % (l. 936-937) ; `residents` absent → logements pleins (l. 975-976) |

Le test `test_compat` (révision 17 : OK) devient le test de non-régression de cette chaîne.

### 7.3 Migration v10 → v11 (consolidée depuis les sections L de 5.1 à 5.8)

Ordre d'exécution, chaque étape lisant le résultat des précédentes :

1. **Identifiants** : `bid` dans l'ordre de la liste des bâtiments ; `pid` et `hid` dans l'ordre des tableaux ; compteurs du registre = maximum + 1.
2. **Temps** (§8) : `month_start_day` calculé pour garder le mois courant ; `saved_unix` absent, donc aucun rattrapage au premier chargement.
3. **Bâtiments** (5.3) : `bad` → `occ` (`bad ≥ 6` : condamné ; `bad ≥ 3` : abandonné s'il est vide, sinon occupé avec `hp ≤ 30` ; sinon occupé ou vacant). `hp` absent : `100 − 20 × bad`, borné à [10 ; 100]. Puis `bad` est supprimé.
4. **Personnes** (5.1) : `birth` tiré dans la tranche de l'ancien `_age` ; `status`, `sex`, couples.
5. **Groupes** (5.1) : `residents − n` habitants deviennent des ménages pondérés. Contrôle : population migrée = `residents` à ± 1 ménage.
6. **Entreprises** (5.2) : une entreprise par bâtiment ayant `et` ; `work` passe du rang du bâtiment au `fid` ; `skill` tiré ; `savings` = 1 mois de revenu ; surnuméraires mis au chômage et signalés.
7. **Logement** (5.3) : `unit_type`, `lease_rent` = loyer de marché, `housing_state` ; débordements relogés ou « Hébergé » ; `_homeless` → ménages « Rue ».
8. **Services** (5.4) : institutions à effectif complet ; `sante`, `edu` ; droits ouverts reconstruits au premier mois.
9. **Mobilité** (5.5) : `cars`, `mode`, `pmr` ; `buses` selon l'ancienne formule ; `fare` = 1,50 €, avec un message proposant la gratuité ; tableaux de trajets complétés.
10. **Vie sociale** (5.6) : préférences tirées ; aucun lien, amorçage pendant 3 jours ; dimensions recalées sur `b.sat` à ± 0,02.
11. **Environnement** (5.7) : air à l'équilibre ; sols estimés ; plans d'eau ; climat du jour.
12. **Gouvernance** (5.8) : grand livre ouvert avec le solde ; `contracts` → politiques « contrat » ; opinion à `0,5 + mood` ; impôt foncier à 3 ; faillite (6 mois négatifs) → tutelle ; partis prédéfinis, premier scrutin un mandat plus tard ; aucune fin de partie pendant 30 jours.
13. **Générateurs** : états initiaux dérivés de la graine de la partie.
14. **Contrôles** : population, nombre de bâtiments, solde, nombre d'incidents ouverts, tous identiques à l'entrée. Toute différence figure dans le rapport.

Critère d'acceptation (repris de la phase 6, T-INT-06, et de 5.6) : après migration, les indicateurs affichés au premier jour (population, chômage, moral, solde) sont à ± 3 points ou ± 1 % de ceux de la révision 17 sur la même sauvegarde.

### 7.4 Conservation des anciennes sauvegardes

- **Le fichier v10 d'origine n'est jamais réécrit par le chargement.** La migration se fait en mémoire.
- À la **première sauvegarde v11** dans un emplacement qui contenait un fichier v10, ce fichier est copié en `ville_N.v10.json` avant l'écriture atomique. Il n'est jamais supprimé automatiquement [DÉC P7-D1].
- Une sauvegarde v11 n'est pas lisible par la révision 17 (décision P4-D2 A, sens unique). Le fichier `ville_N.v10.json` permet de revenir à l'ancienne version du jeu.
- **Aucune ancienne sauvegarde n'est abandonnée** : les versions 1 à 10 restent chargeables. Les versions 1 à 5 perdent seulement ce qu'elles n'avaient pas (ménages réels), comme aujourd'hui.

---

## 8. Temps et calendrier dans la sauvegarde

Modèle validé le 10 décembre : un jour = 120 s ; vrais mois de 28 à 31 jours ; semaine de 7 jours ; une année de vie = 3 jours ; pas d'année de calendrier affichée.

- **Révision 17** : `_month_index = _last_day / DAYS_PER_MONTH` (`city_life.gd:225`), avec des mois fixes de 30 jours (`city_data.gd:68`).
- **v11** : `clock.month_index` (nombre de mois écoulés depuis le début de la partie) et `clock.month_start_day` (jour où le mois courant a commencé). Le mois du calendrier vaut `month_index mod 12`, et sa longueur se lit dans une table fixe de 12 mois (février à 28 jours).
- **Migration** : soit `d` le rang du jour dans le mois de 30 jours de l'ancienne sauvegarde. Si `d` dépasse la longueur du mois réel, il est ramené à la longueur − 1 et la fin de mois a lieu le lendemain. `month_start_day = jour courant − d`. Le mois courant et les échéances mensuelles (prêts, contrats, droits) sont donc conservés.
- **Proratisation (manque M2 de la phase 6)** : les flux quotidiens aujourd'hui divisés par 30 (`city_life.gd:193`) le sont par la longueur du mois courant, lue dans `clock`. Le total mensuel ne change donc pas d'un mois à l'autre.
- **Rattrapage d'absence** : `meta.saved_unix` (`Time.get_unix_time_from_system()`, temps universel) remplace la date locale pour le calcul. `saved_local` reste affiché. Le rattrapage vaut un jour de jeu par minute d'absence, plafonné à 30 jours, désactivable dans les paramètres du joueur (`parametres.cfg`, pas dans la ville). Le coût et le déroulement sont décrits dans `07_02_PERFORMANCES.md` §9.
- Pendant le rattrapage, `clock.catching_up` vaut vrai (manque M3). S'il est sauvegardé à vrai (fermeture pendant un rattrapage), le rattrapage reprend au chargement suivant pour la durée restante, et l'absence n'est pas comptée deux fois.

---

## 9. Sauvegarde automatique

**Constat :** il n'y a aucune sauvegarde automatique. Le modèle de temps validé fait tourner le jeu fenêtre réduite. Une longue partie laissée sans surveillance peut donc être perdue sur un arrêt brutal, par exemple une mise à jour du système ou une batterie vide.

**Proposition [DÉC P7-D2] :**
- Sauvegarde automatique à chaque clôture de mois (une heure de jeu à × 1) et à la fermeture du jeu.
- Elle va dans un emplacement « Auto » distinct des 3 emplacements du joueur, avec deux fichiers en rotation (`auto_a`, `auto_b`), et n'écrase jamais un emplacement du joueur.
- Elle est désactivable dans les paramètres. Le joueur la recharge comme un emplacement normal.

---

## 10. Points de contrôle de cohérence (exécutés après chaque chargement)

Ils prolongent les contrôles automatiques de l'architecture (§9) :
- population = Σ (taille × poids) des ménages ;
- chaque personne a un ménage, chaque ménage non « Rue » a un logement existant ;
- employés d'une entreprise = personnes dont `work` = son `fid`, et ≤ ses postes ;
- Σ des écritures du grand livre depuis l'ouverture = solde − solde d'ouverture ;
- aucun identifiant ≥ compteur du registre ;
- aucun lien social non réciproque.

Un échec est réparé selon le §4.2 et inscrit dans le rapport de chargement. Il ne bloque jamais seul le chargement.

---

## 11. Tests proposés (aucun exécuté)

| ID | Objet | Critère |
|---|---|---|
| T-SAV-01 | Aller-retour v11 | Sauvegarde puis rechargement : dictionnaire identique (hors `meta.saved_*`), mêmes identifiants |
| T-SAV-02 | Écriture atomique | Arrêt simulé après chaque étape 1 à 5 du §6.2 : l'emplacement reste chargeable (l'ancien fichier ou le `.bak`) ; `.tmp` orphelin supprimé au démarrage |
| T-SAV-03 | Disque plein simulé | Échec signalé, emplacement d'origine intact |
| T-SAV-04 | Migration v10 → v11 | Les 3 sauvegardes de test et l'emplacement 3 de `test_compat` : contrôles du §7.3 étape 14 ; indicateurs à ± 3 points ; aucun `bad` |
| T-SAV-05 | Chaîne complète | Sauvegardes de format 1, 5, 6, 8, 9 et 10 (générées par les révisions concernées) chargées en v11 |
| T-SAV-06 | Reproductibilité de la migration | Deux migrations du même fichier donnent le même dictionnaire, octet pour octet |
| T-SAV-07 | Références cassées | Fichier modifié : 10 `work` invalides → 10 réparations dans le rapport, population conservée (au lieu d'une recréation) |
| T-SAV-08 | Déterminisme après rechargement | T-INT-06 et T-INT-09 de la phase 6 : partie continue et partie sauvegardée puis rechargée à J+1, identiques après 30 jours |
| T-SAV-09 | File du lendemain | Sauvegarde le jour d'une fermeture d'entreprise : le chômage du quartier est recalculé le lendemain du rechargement, une seule fois |
| T-SAV-10 | Calendrier | Sauvegarde v10 au jour 29 d'un mois de 30 jours → février : fin de mois le lendemain, aucune échéance perdue ni doublée |
| T-SAV-11 | Rattrapage | `saved_unix` reculé de 2 h → 30 jours rattrapés ; de −1 h (horloge en arrière) → aucun ; fermeture pendant un rattrapage → reprise du reste |
| T-SAV-12 | Conservation v10 | Première sauvegarde v11 dans un emplacement v10 : `ville_N.v10.json` présent et identique à l'original |
| T-SAV-13 | Écran des emplacements | `meta` lu sans analyser le fichier entier ; anciennes sauvegardes toujours affichées |
| T-SAV-14 | Ville vide | Sauvegarde sans agents : aucune erreur dans la console (A11) |
| T-SAV-15 | Sauvegarde automatique | Clôture de mois → `auto_a` puis `auto_b` en alternance ; emplacements du joueur inchangés |

---

## 12. Points de décision

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P7-D1** | Conservation des sauvegardes v10 | A : copie `ville_N.v10.json` à la première sauvegarde v11, jamais supprimée automatiquement ; B : seulement le `.bak` tournant | **A** : c'est le seul moyen de revenir à la révision 17 avec sa ville (P4-D2 est un sens unique) |
| **P7-D2** | Sauvegarde automatique | A : à chaque fin de mois et à la fermeture, emplacement « Auto » en rotation, désactivable ; B : aucune | **A** : le jeu tourne fenêtre réduite, donc le risque de perte est réel |
| **P7-D3** | Rechargement strictement identique | A : générateurs par système, états sauvegardés ; B : seulement les données, le hasard repart d'une graine fixe | **A** : nécessaire aux tests T-INT-06 et T-INT-09 ; coût négligeable (une dizaine d'entiers) |
| **P7-D4** | Seuil de réparation au chargement | A : avertissement au-delà de 5 % de personnes réparées, chargement possible ; B : refus du chargement au-delà du seuil | **A** : ne jamais rendre une ville inaccessible ; le joueur décide |

Les choix déjà validés (écriture atomique, version 11, sens unique P4-D2, migrations par saut, règles de migration de chaque dimension) ne sont pas redemandés.

**Décidé le 10 décembre 2026 : P7-D1 A, P7-D2 A, P7-D3 A, P7-D4 A (recommandations retenues). Phase validée le 10 décembre 2026.**
