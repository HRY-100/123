# Rapport d'intervention I-01-07 — Générateurs aléatoires par système

Date : 11 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

Lancée après la validation de I-01-04 par le propriétaire (« valider ok pour recommandations »).

## 1. État initial et point de restauration

- Départ : commit de validation de I-01-04, copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-07`. Retour arrière : `git checkout avant-I-01-07 -- bench/ outils/tests/`, puis supprimer `outils/tests/test_i0107.gd`, `determinisme_30j.gd` et `compare_determinisme.py`.

## 2. Constat de départ (inventaire des tirages de la simulation)

- **Générateur global, jamais semé** : les missions (`randi()`, `randf()`, `randf_range()`, 5 endroits). Il change à chaque lancement du jeu.
- **Météo semée sur l'horloge du système** (`weather.gd`, `randomize()`).
- **Graines fixes, jamais remises à zéro entre deux parties** : habitants (2027), entreprises (4021), secours (9090), camions et bennes (4242).
- **Générateur partagé entre le rendu et la simulation** (`_rng` de `bench_scene.gd`). Il servait à la croissance de la ville (choix des parcelles, couleur, hauteur et étages des bâtiments), aux densifications, aux événements, à la précarité et aux soupes populaires, mais aussi au dessin des campements, des arbres et des toits. Le dessin consommait donc des tirages de la simulation.
- **Mélange sur le générateur global** : `spots.shuffle()` dans le placement des campements. Ce placement entre dans le calcul de la misère, donc de la satisfaction.

## 3. Ce qui change

1. **`registry.rng(nom)`** (dans `bench/registry.gd`, créé en I-01-04) renvoie le générateur d'un système.
   - Graine de chaque générateur : dérivée de la **graine de la partie** (`_map_seed`, déjà sauvegardée sous `"seed"`) et du nom du système.
   - `set_game_seed(graine)` est appelé à chaque nouvelle partie et à chaque chargement. Il ressème les générateurs **sur place**, si bien qu'un module peut garder la référence reçue une fois.
   - `rng_states()` et `load_rng_states()` donnent et relisent les états en texte (entiers sur 64 bits). Ils sont testés, mais pas encore branchés sur la sauvegarde : ce sera le format 11, en I-01-08.
2. **Générateurs par système** :

   | Système | Modules |
   |---|---|
   | `croissance` | construction, densification, modernisation (`city_build`, `city_life`) |
   | `evenements` | incendies, délinquance, épidémies, accidents (`city_life`) |
   | `logement` | précarité, soupes populaires, campements (`city_life`) |
   | `demographie` | arrivées, choix du logement, déménagements, horaires (`citizens`) |
   | `emploi` | embauches, licenciements, choix de l'employeur (`citizens`) |
   | `mobilite` | mode de transport, sorties, trajets (`citizens`) |
   | `economie` | entreprises (`economy`) |
   | `secours` | `dispatch` |
   | `climat` | météo (`weather`) |
   | `missions` | missions, dilemmes, titres de la semaine (`missions`) |
   | `flotte` | camions, bennes, épaves (`fleet`) |

   Les noms diffèrent un peu de la liste de `07_01` §5.4 : `croissance`, `evenements`, `emploi` et `flotte` ont été ajoutés, et les modules actuels ne sont pas encore découpés comme la cible.
3. **Rendu, terrain, piétons et trafic** : ils gardent leurs générateurs, comme prévu. `_rng` (bench_scene) ne sert plus qu'au dessin.
4. Le mélange des campements se fait sur le générateur `logement`.
5. **Contrôle du code** :
   - **C-07** est devenue active : aucun `randi()` ou `randf()` global dans la simulation ;
   - nouvelle règle **C-12** : aucune graine fixe, aucun `randomize()`, `shuffle()` ni `pick_random()` dans la simulation.

   Les fichiers contrôlés incluent maintenant `fleet.gd` et `city_build.gd`. La seule exception est la graine des détails dessinés d'un bâtiment, qui relève du rendu.

**Format de sauvegarde inchangé.**

## 4. Tests réellement exécutés

Journaux : `rapports/journaux_I-01-07/`.

### 4.1 `test_i0107` (nouveau)

- **Registre** :
  - même graine et même système donnent la même suite ;
  - un autre système ou une autre graine donnent une autre suite ;
  - `set_game_seed` ressème sur place ;
  - les états relus en texte redonnent le même tirage suivant.
- Chaque module tire bien sur le générateur de son système, et les générateurs de la ville sont distincts de celui du rendu.
- Deux constats, dans un même processus (voir le §4.3).

### 4.2 T-INT-09 : deux parties de même graine et mêmes actions (critère d'acceptation)

Méthode :
- `test_i0107` construit la ville de référence et la sauvegarde (emplacement 6) ;
- deux processus Godot indépendants chargent cette sauvegarde, arbre en pause, puis enchaînent 30 jours d'étapes quotidiennes (`determinisme_30j.gd`) ;
- `compare_determinisme.py` compare les deux états finaux, c'est-à-dire la sauvegarde complète, sans la date système ni la caméra.

Résultat sur ce code :
- **états identiques**, au départ et après 30 jours (argent 457 501,03 des deux côtés).

**Contre-épreuve exécutée** sur le code d'avant (`avant-I-01-07`), même méthode et même sauvegarde :
- **différents** après 30 jours : les **missions** diffèrent, à cause du générateur global, semé autrement à chaque lancement.

### 4.3 Ce que le critère ne couvre pas encore (constats)

- **Avec des images entre les jours** : les habitants, la flotte, la météo, le trafic (dans son propre fil) et les « effets de la ville » avancent à chaque image, au rythme du temps réel. Deux parties ne voient pas le même nombre d'images, ni les mêmes durées d'image. Elles divergent donc (§4.4).

  Ce n'est plus une question de graines, mais de travail fait à l'image plutôt qu'à l'étape d'horloge. La feuille de route le traite en partie avec l'instantané du trafic (I-01-10). Le reste (habitants à l'image, effets en temps réel) n'est attribué à aucune intervention pour l'instant : **à décider**.
- **Rechargement dans le même processus** : deux chargements successifs de la même sauvegarde ne donnent pas le même état de départ. La satisfaction de 627 bâtiments diffère, car elle est recalculée au chargement avec des valeurs non sauvegardées, reprises de la partie d'avant.

  Cela relève de I-01-08 (T-INT-06 : sauvegarde complète, puis rechargement qui suit le même cours).

### 4.4 Série complète (version finale, tests lancés un par un)

La série a été faite deux fois.

**Première série (rangée dans `serie1/`)** :
- deux défauts de méthode de ma part :
  - mon test utilisait l'emplacement 7, que `test_etat` remplit volontairement d'une sauvegarde abîmée, donc les parties de déterminisme n'ont pas pu charger. Corrigé : emplacement 6 ;
  - pendant la fin de cette série, j'ai relancé `test_phase3` et `test_phase3b` en parallèle par erreur. Les résultats de fin de série (`test_input`, comparaisons) ne sont donc pas fiables, et la série a été refaite.
- `test_phase3` a eu 2 échecs : « 1 bâtiment trop plein » d'employés, avant et après rechargement. Il a réussi (19/19) à ses 3 autres passages, dont la deuxième série.

**Deuxième série (version finale)** :
- `test_socle` 15/15 ; `test_i0101` 10/10 ; `test_i0102` 15/15 (horloge 5,80 ms au plus par image) ; `test_i0103` 15/15 ; `test_i0104` 17/17 ; `test_i0107` 9/9 ;
- `test_etat` 10 contrôles OK, aucun échec ; `test_run` « TEST FIN » ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase45` 29/29 ;
- `test_input` 38/38 au premier passage ;
- **`test_phase3b` : 24/26.** Les 2 échecs : « aucun taxi affiché » et « personne ne monte dans le bus ». Voir le §4.5.
- **T-INT-09** (deux processus, sans image) : **identiques**, au départ et après 30 jours (argent 457 501,46 des deux côtés). C'est la deuxième confirmation, après celle du §4.2.
- Deux processus avec 5 images par jour : identiques au départ, **différents** après 30 jours. Les différences portent sur les bâtiments (points de vie, satisfaction, comptes des entreprises), l'argent (458 371,00 contre 458 374,49) et la population. C'est attendu (§4.3).
- `test_audit` : `_end_of_day` 20,0 ms (18,6 en I-01-04), `_end_of_month` 3,7 ms.
- Contrôle du code : **6 règles actives** (C-07 à C-12), 0 échec.
- Aucune erreur de script.
- Les comparaisons de la deuxième série ont d'abord échoué à cause d'un chemin de dossier faux dans mon script de lancement. Je les ai relancées à la main sur les fichiers produits, et j'ai corrigé le script.

**Comparaison sur 30 jours avec I-01-04** (`aleas_a`, `aleas_b`) :
- écart de **3,63 % au plus** (ménages au jour 30) ;
- entreprises 527 contre 543 ; bâtiments 1 388 contre 1 392 ; logements 9 060 contre 9 042 ;
- entre deux passages du même code : 0,32 %.

Cause : la ville de référence elle-même est construite autrement. La croissance tire maintenant sur son propre générateur, semé depuis la graine de la partie, au lieu du générateur du rendu à graine fixe. C'est le risque annoncé dans la feuille de route : « les tirages changent ».

### 4.5 `test_phase3b` : cause trouvée, décision demandée

Répétitions, chacune lancée seule :
- nouveau code : échoue **2 fois sur 3** (24/26, puis 25/26), réussit 1 fois (26/26) ;
- code d'avant : réussit **3 fois sur 3**.

J'ai fait une sonde temporaire (supprimée ensuite) qui construit la ville comme ce test :
- **code d'avant** : la même ville à chaque lancement (1 392 bâtiments, même empreinte), alors que la graine de la carte change. La croissance tirait sur le générateur du rendu, toujours semé à 12345 au démarrage.
- **nouveau code** : une ville différente à chaque lancement (1 373 puis 1 386 bâtiments). La croissance suit la graine de la partie, et `test_phase3b` ne fixe pas cette graine : elle est tirée au hasard.

`test_phase3b` réussissait donc parce qu'il voyait toujours la même ville favorable. Ses deux contrôles fragiles comptent, en temps réel, sur 16 périodes de 1,5 s à vitesse × 4 (environ 0,8 jour de jeu) :
- au moins un taxi affiché ;
- au moins une montée dans le bus sur la ligne posée par le test.

Sur certaines villes, cela n'arrive pas dans ce délai. Je n'ai pas trouvé de signe d'un défaut du jeu, mais je ne peux pas l'exclure complètement.

`test_phase3` (le « bâtiment trop plein » de la première série) est probablement dans le même cas : il construit aussi une ville sans fixer la graine. Ce n'est pas vérifié.

**Je n'ai pas modifié ces tests** : c'est à vous de décider (voir la question en fin de message).

## 5. Critères d'acceptation

- **Deux parties de même graine et mêmes actions identiques sur 30 jours : atteint pour le cœur quotidien de la simulation** (étapes de l'horloge, une partie par processus, sans image entre les jours). Non atteint pour le jeu complet avec images (§4.3), pour des causes hors de I-01-07.
- **Contrôle du code « aucun `randi()` ou `randf()` global dans la simulation » : actif, 0 occurrence.**

## 6. Risques restants

- Les tirages ont changé (nouvelles graines) : une même ville évolue autrement qu'avant, et la ville de référence est construite autrement (§4.4 : 3,63 %).
- `test_phase3b` échoue sur certaines villes (§4.5) : décision demandée.
- La météo, avant aléatoire à chaque lancement, suit maintenant la graine de la partie. Une même carte aura la même suite de temps tant que rien d'autre ne change.
- Le cours d'une partie dépend encore du nombre d'images (§4.3).

## 7. Validation demandée

Valider I-01-07. Suite de la feuille de route : I-01-05 (bus d'événements), puis I-01-06 (grand livre), avant I-01-08 (sauvegarde v11).

## Avenant (11 déc. 2026) : graine de `test_phase3b` fixée

Décision du propriétaire : I-01-07 validée, avec l'option A (fixer la graine dans ce seul fichier de test). Point de restauration : `avant-phase3b-graine`.

Modification de `outils/tests/test_phase3b.gd` :
- `const GRAINE := 4242`, puis `seed(graine)` juste avant `_new_game` : la graine de la carte est toujours la même (15738), donc la ville aussi ;
- l'option `-- --graine N` permet d'essayer une autre graine ;
- le test affiche la graine et la graine de la carte.

Passages réellement exécutés, un à la fois (journaux dans `journaux_I-01-07/phase3b_graine/`) :
- graines 77, 4242, 1234, 2027 et 5, une fois chacune : seule la 77 a échoué (bus) ;
- graine 4242, quatre fois de plus : 1 échec (bus), 3 réussites ;
- graine 77, deux fois de plus : 2 réussites ;
- version finale (graine 4242 par défaut, sans option) : 26/26.

Bilan sur 11 passages :
- taxis et deux-roues : **11 réussites sur 11** ;
- bus (« des habitants attendent à l'arrêt puis montent dans le bus ») : **9 sur 11**. Les 2 échecs ont eu lieu avec des graines qui réussissent à d'autres passages.

Conclusion honnête : fixer la graine a réglé les taxis, mais **pas le bus**. Ce contrôle dépend du temps réel : il observe 36 secondes, et il faut qu'un bus passe à un arrêt où quelqu'un attend. Les réussites tiennent souvent à 1 à 3 montées seulement. C'est une fragilité du test lui-même, présente avant I-01-07 (le code d'avant avait 3 réussites sur 3, avec une ville favorable), et non un changement du jeu. Une décision est demandée.

### Deuxième décision : prolonger l'observation du bus (option A)

Point de restauration : `avant-phase3b-bus`. Modification : si personne n'est encore monté au bout des 36 secondes, le test observe encore, 30 secondes au plus.

Résultat sur 6 passages (journaux dans `journaux_I-01-07/phase3b_bus/`) : **2 réussites, 4 échecs**. Dans les 4 échecs, même avec 30 secondes de plus, personne n'est monté. La prolongation ne suffit donc pas.

Cause trouvée avec une sonde temporaire (supprimée ensuite ; ses sorties sont gardées) :
- les bus roulent normalement : 3 bus sur une boucle de 67 cases, qui servent bien les 4 arrêts ;
- mais un voyageur renonce au bout d'**1 heure de jeu** (`GIVE_UP_H` dans `fleet.gd`), soit 5 secondes de jeu, puisqu'une journée dure 120 secondes ;
- or un bus repasse à un même arrêt environ toutes les **6 heures de jeu** (une boucle dure environ 18 heures de jeu) ;
- la plupart des voyageurs abandonnent donc avant l'arrivée du bus. Un passage relevé : 3 abandons pour 1 montée.

Ce réglage date de la révision 17, donc d'avant les interventions : ce n'est pas une conséquence de I-01-07. Le contrôle ne réussit que si un habitant arrive à l'arrêt moins d'une heure de jeu avant un bus. C'est un problème d'équilibre du jeu (patience des voyageurs face à la fréquence des bus), à décider par le propriétaire.

### Troisième décision : montée vérifiée dans des conditions maîtrisées (option A)

Point de restauration : `avant-phase3b-montee`. Modification de `test_phase3b.gd` seulement :
- la prolongation de 30 secondes est retirée ;
- après l'observation libre, le test place un voyageur au 2e arrêt de la ligne, amène un bus juste avant cet arrêt et le laisse rouler (6 secondes au plus) ;
- le contrôle « des habitants attendent à l'arrêt puis montent dans le bus » exige : des habitants vus en attente pendant l'observation libre, au moins une montée pour le voyageur placé, et ce voyageur n'est plus en attente ;
- les montées obtenues au hasard restent affichées, à titre d'information.

Passages réellement exécutés, un à la fois (journaux dans `journaux_I-01-07/phase3b_montee/`) :
- graine par défaut (4242) : **7 réussites sur 7** (26/26 à chaque fois) ;
- contre-épreuve, avec la capacité des bus mise à 0 le temps d'un passage puis remise en état (`git checkout`) : le contrôle **échoue** bien (0 montée) ;
- graine 1234 : 26/26 ;
- graine 77 : contrôle du bus réussi, mais **contrôle des taxis échoué** (0 taxi affiché). Avec la graine 4242, ce contrôle a réussi 19 fois sur 19 ; il reste donc sensible à la ville, et c'est pourquoi la graine est fixée.

Laissé pour plus tard, sans modification du jeu : la patience des voyageurs (1 heure de jeu) face à la fréquence des bus (environ 6 heures de jeu). Dans une partie normale, les bus doivent rester presque vides (non vérifié en partie réelle).

