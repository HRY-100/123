# Rapport d'intervention I-01-04 — Registre et identifiants stables

Date : 11 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

Lancée après la validation de I-01-03 par le propriétaire (« Validez », en réponse à « Validez-vous I-01-03, pour que je lance ensuite I-01-04 ? »).

## 1. État initial et point de restauration

- Départ : commit de validation de I-01-03, copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-04`. Retour arrière : `git checkout avant-I-01-04 -- bench/ outils/tests/`, puis supprimer `bench/registry.gd` et `outils/tests/test_i0104.gd`.

## 2. Ce qui change

1. **`bench/registry.gd` (nouveau, environ 50 lignes)** : il attribue les identifiants entiers des bâtiments (`bid`), des personnes (`pid`) et des ménages (`hid`).
   - Un identifiant n'est jamais redonné dans une partie : chaque type a un compteur qui ne fait que monter.
   - Fonctions : `new_id(type)`, `issued(type, id)` pour les contrôles, `reset()`, `save_data()` et `load_data()`.
   - Le registre ne stocke pas les entités.
2. **Bâtiments** : la clé de `_bld` reste un entier, seul son mode d'attribution change. Les quatre endroits qui faisaient `_next_id += 1` appellent maintenant `_registry.new_id("bid")` : zones, services, soupes populaires et chargement. La variable `_next_id` disparaît.
3. **Personnes** (`citizens.gd`) :
   - nouvelle colonne `_pid`, donnée à la création de chaque agent ;
   - table `_pid_idx` (identifiant → position), mise à jour par `_remove_agent`, qui remplace la personne retirée par la dernière du tableau.
4. **Ménages** (`households.gd`) : nouvelle colonne `hid` et table `index_of_hid`, mises à jour par `add` et `remove`. Sans registre (cas d'un usage isolé), `hid` vaut −1.
5. **Contrôles** :
   - l'invariant **INV-07** couvre maintenant les trois types : chaque identifiant a bien été attribué, aucun doublon, tables exactes ;
   - nouvelle règle bloquante **C-11** : plus aucun `_next_id` dans le code.

**Format de sauvegarde inchangé** (format 10). Les identifiants ne sont pas encore écrits : un chargement renumérote tout, comme la révision 17. La conservation des identifiants au chargement est prévue pour le format 11 (I-01-08), comme dans la feuille de route. Les fonctions `save_data` et `load_data` du registre existent et sont testées, mais ne sont pas encore branchées sur la sauvegarde.

### Ce qui n'a pas été fait (hors périmètre de I-01-04)

- `remap` (correspondance entre le rang dans une ancienne sauvegarde et le nouvel identifiant) : il ne sert qu'à la migration vers le format 11, donc à I-01-08.
- Identifiants des entreprises, institutions, lignes, etc. (`07_01` §3.2) : ils viendront avec les modules concernés.

### À noter

L'annulation (Ctrl+Z) d'une démolition remet le bâtiment avec son ancien identifiant. C'est le même bâtiment qui revient, pas un identifiant donné à une autre entité ; ce comportement existait déjà et je ne l'ai pas changé.

## 3. Tests réellement exécutés

Journaux : `rapports/journaux_I-01-04/`.

### 3.1 `test_i0104` (nouveau) : **17 réussis, 0 échec**

- **Registre seul** : les identifiants montent de 1 en 1 par type ; les compteurs sont relus tels quels ; un compteur absent ou invalide repart à 1.
- **Ville de référence** : 2 750 personnes et 1 176 ménages ont chacun un identifiant ; INV-07 est vrai.
- **10 000 retraits aléatoires** (critère d'acceptation) : 10 000 personnes retirées, par 4 312 ménages entiers, en remplissant la ville au fur et à mesure.
  - Les tables identifiant → position sont **exactes**.
  - **Aucun identifiant n'est réutilisé** par les nouvelles personnes ou les nouveaux ménages.
  - Les invariants actifs sont vrais.
  - Coût : 194 ms au total, soit 19 µs par personne retirée, remplissage compris.
- **360 jours de jeu** (critère d'acceptation), 2 images par jour pour laisser les ménages arriver et partir :
  - **aucun identifiant n'est réapparu** après sa disparition, alors que 551 bâtiments, 1 307 personnes et 649 ménages ont disparu ;
  - les compteurs n'ont fait que monter ;
  - INV-07 était vrai tous les 30 jours.
- **Sauvegarde puis chargement** : effectifs identiques, tables exactes, identifiants renumérotés à partir de 1 (attendu au format 10).

**Contre-épreuve exécutée** : j'ai retiré volontairement la mise à jour de la table des personnes lors d'un retrait. Le test échoue alors sur 3 contrôles (tables fausses dès le premier retrait, INV-07 faux). Le code a été rétabli ensuite.

### 3.2 Tests existants (lancés un par un, version finale)

- `test_socle` 15/15 ; `test_i0101` 10/10 ; `test_i0102` 15/15 ; `test_i0103` 15/15 ; `test_etat` 10 contrôles OK, aucun échec ; `test_run` « TEST FIN » ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase3b` 26/26 ; `test_phase45` 29/29.
- Aucune erreur de script dans les journaux.
- `test_input` (écran virtuel 1920 × 1080) : au premier passage, 35 contrôles réussis puis **plantage de Godot** à l'entrée en Flânerie. C'est le même message qu'en I-01-02 (« The caller thread can't call the function propagate_notification() », signal 11). Relancé seul : **38/38**.

  Ce plantage s’est produit 2 fois sur 5 passages depuis I-01-02, toujours au même endroit, une partie qui ne touche ni l'horloge, ni le calendrier, ni les identifiants. Il n'a pas été vu à la révision 17, mais les essais y étaient trop peu nombreux pour l'exclure. **À examiner** : c'est probablement un défaut de fils d'exécution (un nœud modifié hors du fil principal), non vérifié.
- `test_audit` : `_end_of_day` 18,6 ms (18,3 en I-01-03), `_end_of_month` 3,8 ms (3,6).
- Contrôle du code : **4 règles actives** (C-08 à C-11), 0 échec.
- Non relancés : `test_ui` et `test_ui_rapide`, qui font des captures et demandent une carte graphique.

### 3.3 Comparaison sur 30 jours (information)

J'ai fait deux passages (`registre_a`, `registre_b`) et je les ai comparés à ceux de I-01-03 (`calendrier_a`, `calendrier_b`) :

- entre I-01-03 et I-01-04 : 1,47 % au plus (employés au jour 19) ; chômage 0,3 point au plus ;
- entre deux passages de I-01-04 : 0,28 % ; entre deux passages de I-01-03 : 2,06 %.

Au jour 30, les deux versions sont égales à la dizaine près : habitants 4 005 ; argent 457 304 à 457 327 ; bâtiments 1 392 ; entreprises 543.

Les identifiants n'entrent dans aucun calcul et ne consomment aucun tirage aléatoire : on ne s'attendait à aucun écart propre à I-01-04.

## 4. Critères d'acceptation

- **Aucun identifiant réutilisé sur 360 jours : atteint** (§3.1).
- **Tables identifiant → position exactes après 10 000 retraits aléatoires : atteint** (§3.1).
- Tests prévus par la feuille de route : INV-07, `test_menages` (20/20) et `test_etat` (10 contrôles OK) : faits. Pour T-DEM-06, seule la partie identifiants est faisable : chaque nouvelle personne reçoit un `pid` jamais vu, ce que couvre le §3.1. Les naissances n'existent pas encore.

## 5. Risques restants

- Tant que le format 11 n'existe pas, les identifiants changent à chaque chargement. Rien ne les utilise encore d'une session à l'autre, donc ce n'est pas un problème aujourd'hui. Ce le deviendra pour le journal d'événements (I-01-05) s'il est sauvegardé avant I-01-08.
- Plantage intermittent de `test_input` en Flânerie (§3.2), antérieur à I-01-04 et sans lien apparent : à examiner.
- Mémoire : une colonne de 4 octets par personne et par ménage, plus deux dictionnaires (environ 5 000 entrées au plus). C'est négligeable.

## 6. Validation demandée

Valider I-01-04. Prochaine intervention prévue : I-01-07 (générateurs aléatoires par système), selon l'ordre de la feuille de route.
