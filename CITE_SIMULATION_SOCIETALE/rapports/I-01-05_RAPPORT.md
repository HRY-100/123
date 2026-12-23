# Rapport d'intervention I-01-05 — Bus d'événements

Date : 11 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

Lancée après la validation par le propriétaire de I-01-07 et de la modification de `test_phase3b` (« Validé », en réponse à « Validez-vous cette modification de `test_phase3b`, et voulez-vous que je lance I-01-05 ? »).

## 1. État initial et point de restauration

- Départ : commit 092ec5e (I-01-07 et `test_phase3b` validés), copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-05`. Retour arrière : `git checkout avant-I-01-05 -- bench/ outils/tests/`, puis supprimer `outils/tests/test_i0105.gd` et `outils/tests/journal_30j.gd`.

## 2. Ce qui change

Fichiers modifiés : `bench/events.gd`, `bench/sim_clock.gd` (les deux prévus par la feuille de route), et `outils/tests/invariants.gd` (INV-10 et INV-12 activés).

1. **Enregistrements numérotés** (`events.gd`). Chaque événement devient un enregistrement au format de l'architecture §5.2 :
   - `id` (numéro jamais réutilisé dans une partie), `kind`, `day`, `src`, `ids`, `vals`, `cause`, `text` ;
   - deux champs de service : `prio` (priorité de l'étape qui l'a publié) et `depth` (profondeur dans une cascade).
2. **Deux façons de publier :**
   - `post(kind, text, n, vals)` reste **inchangé pour les appelants** : il crée un enregistrement avec `src = "?"`, puis fait exactement ce qu'il faisait (compteurs, regroupement, journal, bandeau, Quotidien) ;
   - `emit_record(rec)` (nouveau) publie un enregistrement complet et renvoie son numéro.
3. **Abonnements** : `subscribe(kind, priorité, fonction)` ; `kind = "*"` reçoit tout. `unsubscribe_all()` et `en_attente()` servent aux tests.
4. **Règle de livraison P6-D2** (décision du 10 décembre) :
   - publié pendant une étape de priorité *p* : reçu **le jour même** par les abonnés de priorité supérieure à *p*, **le lendemain** par les autres ;
   - publié hors des étapes de l'horloge (pendant une image, par une action du joueur) : reçu par tous **le lendemain** ;
   - l'horloge prévient le bus avant chaque étape et après la dernière étape de chaque jour (`avant_etape`, `apres_etape`, `fin_de_jour` dans `sim_clock.gd`). Un abonné de priorité *s* reçoit donc ses événements juste après les étapes de priorité ≤ *s* ;
   - même priorité : ordre d'abonnement, puis ordre de publication.
5. **Idempotence** : chaque enregistrement retient les abonnés qui l'ont reçu ; il n'est jamais livré deux fois au même abonné. Il quitte la file quand tous ses abonnés l'ont reçu.
6. **Cascades bornées** : un événement causé par un autre a la profondeur de sa cause + 1. Au-delà de 3 [PI], il est enregistré et affiché, mais n'est plus livré (compteur `bloques`). La file se vide à chaque étape.
7. **Causes** : une cause qui ne renvoie pas à un événement plus ancien est comptée (`causes_invalides`) ; l'invariant INV-10 la signale. Les 256 derniers enregistrements sont gardés pour suivre les causes.
8. **Journal affiché** : il lit toujours `entries`, sans aucun changement.

**Aucun module du jeu ne s'abonne encore.** Les branchements viendront avec les interventions qui en ont besoin (grand livre I-01-06, puis les dimensions). Le comportement du jeu est donc inchangé.

**Format de sauvegarde inchangé** (format 10). Les événements en attente de livraison ne sont pas sauvegardés : un chargement vide la file. La sauvegarde de cette file est prévue avec le format 11 (I-01-08, `07_01` §5.5). Comme aucun module n'est abonné, la file reste vide en jeu normal.

## 3. Tests réellement exécutés

Journaux : `rapports/journaux_I-01-05/`.

### 3.1 `test_i0105` (nouveau) : **22 réussis, 0 échec**

- **Compatibilité de `post()`** : même ligne de journal `[date, type, texte]` qu'avant, enregistrement numéroté avec `src = "?"`, compteurs, événement sans texte compté sans ligne ; `emit_record` écrit aussi sa ligne et renvoie son numéro.
- **T-INT-10 (critère d'acceptation)** : une étape de priorité 40 publie 2 événements par jour pendant 3 jours.
  - L'abonné de priorité 45 reçoit les 6 **le jour même**.
  - L'abonné de priorité 20 les reçoit **le lendemain** (les 4 des deux premiers jours ; ceux du 3e jour arrivent le jour suivant).
  - Deux abonnés de priorité 45 : ordre d'abonnement, puis ordre de publication.
- **Hors des étapes** : un événement publié par le test entre deux jours est reçu par les 3 abonnés le lendemain.
- **Idempotence (INV-12, critère d'acceptation)** :
  - relancer la livraison du même jour ne livre rien de plus ;
  - rejouer les étapes d'un jour ne livre que les 2 nouveaux événements, et seulement aux abonnés de priorité 45 ce jour-là ;
  - aucun abonné n'a reçu deux fois un même événement.
- **Cascades** : deux abonnés se renvoient des événements en chaîne. Profondeurs livrées : 0, 1, 2, 3 ; le suivant est bloqué ; la file est vide ensuite.
- **INV-10** : une cause plus ancienne est acceptée ; une cause « future » est signalée.
- **À × 8 avec de vraies images** (étapes réparties sur plusieurs images) : même règle de livraison (6 réceptions le jour même, 4 le lendemain).
- **10 jours** avec tous les invariants actifs, dont INV-10 et INV-12 : aucun échec.
- **Sauvegarde puis chargement** : la file repart vide, les abonnements restent en place.

### 3.2 Journal à l'écran inchangé (critère d'acceptation)

`outils/tests/journal_30j.gd` (nouveau) charge l'emplacement 6, sans image, puis joue 30 jours. Il écrit tout ce que le joueur peut lire des événements : lignes du journal, bandeaux, compteurs de la semaine, du mois et du total, articles du Quotidien.

Lancé sur l'ancien code (`avant-I-01-05`, copie de travail séparée, retirée ensuite) puis sur le nouveau : **les deux fichiers sont identiques à l'octet près** (3 lignes de journal, 11 articles, argent 457 501,46 des deux côtés). Fichiers : `journaux_I-01-05/avant.json` et `apres.json`.

**Contre-épreuve exécutée** : j'ai remplacé la règle de livraison par « tout le jour même ». `test_i0105` échoue alors sur 3 contrôles : la priorité 20 reçoit le jour même, le jour rejoué livre trop, et la règle est fausse à × 8. J'ai ensuite remis le fichier à l'identique, ce que j'ai vérifié octet par octet (`contre_epreuve_tout_le_jour_meme.log`).

### 3.3 Série complète (version finale, tests lancés un par un)

- `test_socle` 15/15 ; `test_i0101` 10/10 ; `test_i0102` 15/15 ; `test_i0103` 15/15 ; `test_i0104` 17/17 ; `test_i0107` 9/9 ; `test_i0105` 22/22 ;
- `test_etat` 10 contrôles OK, aucun échec ; `test_run` « TEST FIN » ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase3b` 26/26 ; `test_phase45` 29/29 ;
- `test_input` (écran virtuel 1920 × 1080) : 38/38, sans plantage ;
- T-INT-09 (deux processus, même sauvegarde, 30 jours sans image) : **identiques** ;
- `test_audit` : `_end_of_day` 19,2 ms (20,0 en I-01-07), `_end_of_month` 3,9 ms (3,7) ; écarts du même ordre que d'une série à l'autre ;
- contrôle du code : 6 règles actives, 0 échec ;
- aucune erreur de script dans les journaux. Le message « Parameter "t" is null » au rechargement d'une partie existait déjà avant cette intervention (journaux de I-01-07).

## 4. Critères d'acceptation

- **Un événement publié à la priorité 40 est reçu le jour même par 45 et le lendemain par 20 : atteint** (§3.1, avec `run_days` et à × 8).
- **Aucun événement traité deux fois : atteint** (§3.1, INV-12 actif).
- **Journal à l'écran inchangé : atteint** (§3.2).
- Tests prévus : T-INT-10, INV-10, INV-12 : faits.

## 5. Risques restants

- La file d'attente n'est pas sauvegardée avant le format 11 (I-01-08). Sans abonné dans le jeu, cela n'a pas d'effet aujourd'hui ; il faudra la sauvegarder avant que des modules s'abonnent, ou accepter que des événements du jour soient perdus au chargement.
- Les numéros d'événements repartent de 1 à chaque chargement (comme les identifiants de I-01-04 avant le format 11).
- Un événement publié pendant une image (hors des étapes) dépend du moment où l'image tombe ; il reste livré le lendemain, donc l'ordre de livraison est stable, mais son jour d'émission suit le temps réel. C'est la même limite que celle constatée en I-01-07 pour le travail fait à l'image.
- Coût : un petit dictionnaire par événement publié et 256 enregistrements gardés ; voir le §3.3 pour la mesure de `_end_of_day`.

## 6. Validation demandée

Valider I-01-05. Prochaine intervention prévue : I-01-06 (grand livre), selon l'ordre de la feuille de route.
