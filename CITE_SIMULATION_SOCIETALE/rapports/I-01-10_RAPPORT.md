# I-01-10 — Instantané du trafic (constat A9)

Rédigé le 12 décembre 2026. **Intervention VALIDÉE le 12 déc. 2026** (« Validé, lance I-01-11 ») ; étiquette `I-01-10`.

## 1. État initial et point de restauration

- I-01-09 validée (« oui »), étiquette `I-01-09`.
- Point de restauration : `avant-I-01-10`, sur le même commit (d2fc8af).

## 2. Audit (lecture seule)

Le trafic (`city_sim.gd`) calcule dans un fil séparé (`WorkerThreadPool`, `_tick_task`). Le fil principal lance une tâche et attend qu'elle soit finie avant d'en lancer une autre.

Lectures depuis le fil principal pendant que la tâche peut tourner :
- **`dispatch._new_accident`** lit les tableaux `_v_on` et `_v_seg`. Le fil de calcul les écrit pendant ce temps : il gare les voitures, en fait partir de nouvelles, les fait avancer d'un segment à l'autre. C'est le constat A9 : valeurs incohérentes possibles, et un plantage n'est pas exclu.
- **`dispatch._generate`** lit `on_road` et `stat_stopped`.
- `city_life`, `gestion`, `missions` et `game_scene` lisent seulement le nombre `stat_stopped`. Ce ne sont pas des tableaux. Ces lectures sont hors du constat A9 et ne sont pas changées ici ; elles pourront passer à l'instantané avec le lot L6 (mobilité).

## 3. Modifications

- **`city_sim.gd`** :
  - **Construction.** À la fin de `_tick_task`, le fil de calcul construit une copie dans `_snap_next` (`_make_snapshot`). Pour chaque emplacement de véhicule, elle donne la case où il roule, ou −1. Elle contient aussi `on_road`, `stat_stopped` et `stat_avg_speed`.
  - **Publication.** Le fil principal publie cette copie dans `snapshot` au moment où il constate que la tâche est terminée. Le fil de calcul est alors à l'arrêt, donc aucune lecture ne croise une écriture.
  - **Remise à zéro.** `_setup_agents` vide l'instantané quand le réseau ou le nombre d'agents change.
- **`dispatch.gd`** : `_generate` et `_new_accident` ne lisent plus que `sim.snapshot`. Le tirage de `_new_accident` est le même qu'avant : emplacement au hasard, 10 essais, rue ni vide ni autoroute.
- **`controle_code.py`** : règle C-06 activée (« dispatch ne lit plus l'état interne du trafic »), comme prévu dans l'outil pour I-01-10.

**Coût.** On copie un entier par emplacement de véhicule à chaque calcul : 1 640 emplacements dans la ville de référence.

## 4. Tests exécutés

- **`test_i0110` (nouveau) : 8/8.**
  - Instantané publié pendant que le trafic roule.
  - Instantané cohérent : une case par emplacement, toutes sur la carte.
  - Instantané renouvelé, l'ancienne copie restant intacte.
  - **T-MOB-12** : 1 000 tirages d'accident pendant que le trafic calcule, sans erreur, et chaque accident sur une rue.
  - Instantané vidé quand le réseau change ; tirage sans erreur sur un instantané vide.
- **Mise au point du test :** le premier passage comparait le nombre d'incidents ouverts avant et après les 1 000 tirages. Le jeu crée lui-même des incidents pendant ce temps, donc ce contrôle était faux ; il a été retiré.
- **Contre-épreuve :** publication désactivée → 4 échecs, comme attendu. Code remis.
- **Contrôle du code :** 10 règles actives, 0 échec.
- **Série complète :** voir §5.

## 5. Série complète

Tests lancés un à un (journaux : `journaux_I-01-10/serie/`).

**Verts :**
- socle 15/15, i0101 10/10, i0102 15/15, i0103 15/15, i0104 17/17, i0107 9/9 ;
- i0105 22/22, i0106 23/23, i0108 35/35, i0109 20/20, i0110 8/8 ;
- `test_etat` (10 lignes OK), `test_run` et `test_compat` FIN ;
- ménages 20/20, phase 2 18/18, phase 3b 26/26, phases 4-5 29/29 ;
- `test_audit` : `_end_of_day` 21,7 ms, `_end_of_month` 4,0 ms ;
- T-INT-09 sans image : IDENTIQUES ;
- contrôle du code : 10 règles, 0 échec.

**`test_phase3` : 17/19 dans la série.**
- Les 2 échecs portent sur le même point, avant la sauvegarde puis après le rechargement : 1 employeur a plus de salariés que sa capacité.
- Le même échec était déjà apparu une fois en I-01-07, avant cette intervention.
- Le test construit une ville différente à chaque lancement, car sa graine n'est pas fixée.
- Relancé seul trois fois : 19/19, 19/19, 19/19.
- Le défaut est donc intermittent et ne vient pas de I-01-10. Point ouvert, non corrigé ici.

**`test_input` : plantage connu.**
- Plantage en mode Flânerie, avec le même message qu'en I-01-02, I-01-04 et I-01-09 : `propagate_notification()` appelé depuis un autre fil, puis signal 11. C'est la 4e fois.
- Relancé seul : 38/38.
- Le message désigne un appel fait depuis un autre fil, comme le constat A9. Mais il porte sur un nœud de la scène et non sur les tableaux du trafic, et il existait avant I-01-10. Point ouvert, à examiner à part.

## 6. Critères d'acceptation

- Plus aucune lecture de `sim._v_on` ni de `sim._v_seg` hors du fil de calcul : règle C-06 active, 0 occurrence dans `dispatch.gd`. Dans les autres fichiers, une recherche ne trouve que `sim_benchmark.gd`, l'outil de mesure, qui a ses propres tableaux du même nom et ne lit pas ceux du trafic du jeu.
- 1 000 accidents générés sans erreur : 1 000 tirages, 249 accidents, 0 hors rue.
- Tests verts, hors les deux points intermittents connus (§5).

## 7. Points ouverts

- Le plantage intermittent de `test_input` en Flânerie.
- L'échec intermittent de `test_phase3` : 1 employeur trop plein, sur certaines villes. Je pourrais proposer de fixer sa graine, comme pour `test_phase3b`, mais cela demande votre accord.
- Les lectures de `stat_stopped` par la Gestion, les missions et `city_life`, à faire passer par l'instantané avec le lot L6.
