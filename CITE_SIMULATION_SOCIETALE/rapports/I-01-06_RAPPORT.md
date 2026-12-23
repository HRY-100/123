# Rapport d'intervention I-01-06 — Grand livre

Date : 11 décembre 2026. Machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

Lancée après la validation de I-01-05 par le propriétaire (« Validé, lance I-01-06 »).

## 1. État initial et point de restauration

- Départ : commit 3fd795a (I-01-05 validée, étiquette `I-01-05`), copie de travail propre.
- Point de restauration : étiquette git `avant-I-01-06`. Retour arrière : `git checkout avant-I-01-06 -- bench/ outils/tests/`, puis supprimer `bench/ledger.gd`, `outils/tests/test_i0106.gd` et `outils/tests/budget_62j.gd`.

## 2. Inventaire de départ : qui écrivait la caisse

Recherche des écritures de `_money` dans `bench/` (les numéros de ligne de la feuille de route avaient bougé). J'ai trouvé 11 écritures dans 6 fichiers :

- `city_life.gd` : le flux quotidien (1/longueur du mois du bilan mensuel), les cambriolages sans `dispatch`, les emprunts reçus ;
- `dispatch.gd` : les pertes dues aux cambriolages ;
- `missions.gd` : le coût d'un dilemme ;
- `city_data.gd` : les récompenses (`_reward`) ;
- `game_scene.gd` : la nouvelle partie (2 endroits), le chargement, le remboursement d'une annulation, les dépenses (`_pay`) ;
- `diagnostics.gd` : la caisse remplie pour le test d'endurance.

Hors du jeu, deux outils de test écrivaient aussi la caisse : `forcer.gd` et `prof_gestion.gd`.

## 3. Ce qui change

1. **`bench/ledger.gd` (nouveau)** : le seul écrivain de la caisse.
   - `post(catégorie, montant, cause, exiger_fonds)` : une recette (+) ou une dépense (−). Avec `exiger_fonds`, une dépense non couverte est refusée.
   - `post_groupe(parts, total)` : le flux quotidien. Il fait **un seul** mouvement de caisse, du même montant qu'avant, détaillé par catégorie. Le solde ne change donc pas d'un centime par rapport à la révision 17.
   - `post_euros(catégorie, montant)` : pour les flux en euros réels. Le facteur unique `ECHELLE_EUROS` = 0,002 (manque M4) est appliqué ici et nulle part ailleurs. Aucun flux actuel n'est en euros réels : cette fonction n'a pas encore d'appelant.
   - `open(solde)` : nouvelle partie et chargement.
   - `close_month(rang)` : le mois rejoint l'historique (24 mois au plus [PI]) et un événement « budget » est publié sur le bus, sans bandeau ni ligne de journal.
   - `report(n)`, `ecart()` (pour INV-05), `save_data()` et `load_data()`.
2. **Catégories** :
   - impôts des ménages, impôts des entreprises, commerce, subventions, décisions, services, aides sociales, emprunts, travaux, récompenses, sinistres ;
   - secours (réservé) ;
   - ajustement, pour les outils de test et de diagnostic.

   Une catégorie inconnue est classée en ajustement et signalée.
3. **Les 11 écritures passent par le grand livre** :
   - `_pay` devient une enveloppe de `post("travaux", −montant)`. Le refus faute de fonds et son message ne changent pas.
   - Annulation → travaux (+) ; récompense → récompenses ; dilemme coûteux → décisions ; cambriolages → sinistres ; emprunt → emprunts ; endurance → ajustement.
   - Nouvelle partie et chargement passent par `open`.
   - Pour détailler les impôts, `_monthly_flows` retient en plus la part des ménages (`_flow_income_res`), sans changer le calcul.
4. **`_money` reste lisible partout**, comme avant. Le tableau de bord et Gestion lisent les mêmes variables qu'avant (`_last_net`, `_flow_*`) : rien ne change à l'écran.
5. **Contrôles** :
   - la règle **C-01** (« aucune écriture de `_money` hors `ledger.gd` ») est activée, sans exception : même le chargement passe par le grand livre ;
   - l'invariant **INV-05** (« Σ des écritures = variation du solde », au centime près) est activé ;
   - `forcer.gd` et `prof_gestion.gd` passent par la catégorie ajustement.

**Format de sauvegarde inchangé** (format 10). Le mois en cours et l'historique du grand livre ne sont pas encore sauvegardés : un chargement rouvre le grand livre avec le solde, sans historique. Leur sauvegarde est prévue au format 11 (I-01-08) ; `save_data` et `load_data` sont prêts et testés.

### Ce qui n'a pas été fait (hors périmètre)

- L'onglet Budget de Gestion ne lit pas encore l'historique du grand livre : il continue de montrer le bilan calculé, comme avant.
- Les flux futurs en euros réels (recettes des bus, aides municipales) viendront avec leurs interventions et utiliseront `post_euros`.

## 4. Tests réellement exécutés

Journaux : `rapports/journaux_I-01-06/`.

### 4.1 `test_i0106` (nouveau) : **23 réussis, 0 échec**

- **Σ des écritures = variation du solde, chaque jour (critère d'acceptation)** : sur 45 jours de la ville de référence, l'écart maximal est de **0,000000000 €**. Chaque jour, les catégories font bien le total.
- **Clôture** : une fin de mois pendant ces 45 jours. Le mois clos reprend exactement les écritures du mois ; l'événement « budget » est publié une fois. Impôts des ménages et des entreprises positifs, services négatifs. Le premier mois contient aussi les travaux de construction de la ville de référence.
- **Tous les invariants actifs**, dont INV-05, sont vrais pendant les 45 jours.
- **Chaque écrivain, dans sa catégorie** :
  - `_pay` refuse une dépense non couverte, puis écrit 300 € en travaux ;
  - emprunt en emprunts, récompense en récompenses, dilemme à −120 € en décisions, cambriolage (secours) en sinistres ;
  - `post_euros` applique 0,002 une fois ;
  - `exiger_fonds` refuse une dépense sans fonds ;
  - INV-05 reste vrai après tous ces mouvements.
- **Contre-épreuves dans le test** :
  - une écriture directe de 5 € dans `_money` est détectée par INV-05 (« écart 5,0000 € ») ;
  - une catégorie inconnue est classée en ajustement et signalée.
- **Historique** : 30 clôtures donnent les 24 derniers mois ; `report(3)` renvoie les 3 derniers ; `save_data` / `load_data` relisent mois et historique.
- **Sauvegarde puis chargement** : grand livre rouvert avec le même solde, INV-05 vrai, puis 3 jours sans écart.

### 4.2 Bilan mensuel inchangé (critère d'acceptation)

`outils/tests/budget_62j.gd` (nouveau) charge l'emplacement 6, sans image, et joue 62 jours, soit deux fins de mois. Chaque jour, il écrit le solde et le détail du bilan mensuel : net, impôts, entretien, commerce, subvention, emprunts, contrats, logement social, éclairage.

Lancé sur l'ancien code (`avant-I-01-06`, copie de travail séparée, retirée ensuite) puis sur le nouveau : **les deux fichiers sont identiques à l'octet près**. Au jour 62, le solde est de 426 757,77 € et le net de −27 226,59 €/mois des deux côtés. Fichiers : `budget_avant.json` et `budget_apres.json`.

C'est plus strict que le ± 0,1 % demandé : `post_groupe` fait exactement le même calcul qu'avant.

### 4.3 Contrôle du code (critère d'acceptation)

- 7 règles actives (C-01 et C-07 à C-12), 0 échec.
- **Contre-épreuve exécutée** : j'ai remis pour quelques secondes l'ancienne écriture `game._money -= loss` dans `dispatch.gd`. C-01 échoue et nomme la ligne. Le fichier a ensuite été rétabli à l'identique, vérifié octet par octet (`contre_epreuve_controle_code.log`).

### 4.4 Série complète (version finale, tests lancés un par un)

- `test_socle` 15/15 ; `test_i0101` 10/10 ; `test_i0102` 15/15 ; `test_i0103` 15/15 ; `test_i0104` 17/17 ; `test_i0107` 9/9 ; `test_i0105` 22/22 ; `test_i0106` 23/23 ;
- `test_etat` 10 contrôles OK, aucun échec ; `test_run` « TEST FIN » ; `test_compat` « TEST FIN » ; `test_menages` 20/20 ; `test_phase2` 18/18 ; `test_phase3` 19/19 ; `test_phase3b` 26/26 ;
- **`test_phase45` : 28/29.** L'échec porte sur « criminalité d'un commerce = police, foncier, chômage du quartier, éclairage ». Il ne vient pas du grand livre : voir le §4.5.
- `test_input` (écran virtuel 1920 × 1080) : 38/38 ;
- T-INT-09 (deux processus, même sauvegarde, 30 jours sans image) : **identiques** ;
- `test_audit` : `_end_of_day` 19,3 ms (19,2 en I-01-05), `_end_of_month` 4,2 ms (3,9) ;
- contrôle du code : 7 règles actives, 0 échec ;
- aucune erreur de script dans les journaux.

### 4.5 `test_phase45` : défaut du test, présent avant I-01-06, décision demandée

Passages répétés, chacun lancé seul (journaux dans `journaux_I-01-06/phase45_repetitions/`) :
- nouveau code : 1 échec sur 4 ;
- code d'avant (`avant-I-01-06`) : **4 échecs sur 6** ;
- code d'avant I-01-07 : 3 réussites sur 3.

Ce n'est donc pas une conséquence du grand livre. C'est le même mécanisme que pour `test_phase3b` : depuis I-01-07, ce test construit une ville différente à chaque lancement (sa graine n'est pas fixée). Avant, il voyait toujours la même ville, sur laquelle le contrôle passait.

Cause exacte, trouvée avec une sonde temporaire (supprimée ensuite ; sorties gardées, `sonde_graine_1.log` à `_6.log`) :
- le jeu calcule la criminalité d'une case, puis abaisse sa valeur foncière de 0,2 × criminalité, **bornée à 0** (`city_life.gd`, `_compute_effects`) ;
- le test recalcule la formule à la main et retrouve la valeur foncière d'avant en ajoutant 0,2 × criminalité à la valeur actuelle ;
- sur une case pauvre, dont la valeur a été bornée à 0, cette reconstruction est fausse ;
- les chiffres le confirment exactement : graine 1, écart 0,0555 = 0,35 × 0,2 × 0,7933 ; graine 2, écart 0,0235 = 0,35 × 0,2 × 0,3364. Sur les graines 3, 4 et 5, l'écart est nul ;
- recalculer les effets juste avant la comparaison ne change rien : le jeu est cohérent, c'est la reconstruction du test qui ne l'est pas.

**Je n'ai pas modifié ce test** : décision demandée (voir la question en fin de message).

## 5. Critères d'acceptation

- **Σ des écritures = variation du solde chaque jour : atteint** (§4.1, écart 0 € sur 45 jours ; INV-05 actif).
- **Contrôle du code vert : atteint** (§4.3, C-01 active, contre-épreuve faite).
- **Bilan mensuel inchangé : atteint**, à l'octet près sur 62 jours (§4.2).
- Tests prévus : T-GOV-06 (§4.1 et §4.3), INV-05, `test_run` (§4.4).
- Série complète : verte, sauf un contrôle de `test_phase45`, dont le défaut est antérieur et expliqué (§4.5).

## 6. Risques restants

- Le mois en cours et l'historique du grand livre ne sont pas sauvegardés avant le format 11 (I-01-08). Au chargement, l'historique repart de zéro ; le solde, lui, est exact.
- Un futur écrivain qui contournerait le grand livre serait arrêté par C-01 (contrôle du code) et par INV-05 (tests).
- Les catégories sont celles d'aujourd'hui ; les dimensions suivantes (aides, transports, salaires publics) en ajouteront.
- `test_phase45` échoue sur certaines villes à cause de sa propre reconstruction de la formule (§4.5) : décision demandée.
- Coût : quelques additions par jour et un petit dictionnaire par mois ; voir la mesure de `_end_of_day` au §4.4.

## 7. Validation demandée

Valider I-01-06. Prochaine intervention prévue par la feuille de route : I-01-08 (format de sauvegarde 11), qui sauvegardera aussi les identifiants (I-01-04), la file du bus (I-01-05) et le grand livre (I-01-06).

## Avenant (12 déc. 2026) : correction de `test_phase45` (option A)

Décision du propriétaire : I-01-06 validée, option A pour `test_phase45` (« Validé chx A »). Étiquette `I-01-06` ; point de restauration `avant-phase45-case`.

Modification de `outils/tests/test_phase45.gd` seulement : le contrôle « criminalité d'un commerce » choisit une case de commerce dont la valeur foncière est **> 0**. Sur une telle case, la valeur foncière n'a pas été bornée à 0, et sa valeur d'avant le calcul se retrouve exactement. Le jeu n'est pas modifié.

Passages réellement exécutés, un à la fois (journaux dans `journaux_I-01-06/phase45_case/`) :
- **8 passages, 8 réussites** (29/29), chacun sur une ville différente (graine non fixée) ;
- contre-épreuve n° 1, coefficient de l'éclairage passé de 0,25 à 0,20 dans le jeu : le contrôle **passe quand même**. La case choisie était bien éclairée, donc ce terme y valait 0. Cette contre-épreuve ne prouve rien ; je la garde pour mémoire (`contre_epreuve_eclairage_sans_effet.log`) ;
- contre-épreuve n° 2, constante de la formule passée de 0,42 à 0,40 dans le jeu : le contrôle **échoue**, comme attendu (`contre_epreuve_constante.log`) ;
- après chaque contre-épreuve, `city_life.gd` a été rétabli à l'identique, vérifié octet par octet.

Limite : ce contrôle ne vérifie que les termes de la formule qui comptent sur la case choisie. Sur une case bien éclairée, il ne voit pas le terme d'éclairage. D'autres contrôles du même test couvrent l'éclairage (rues éteintes sans centrale, budget d'éclairage à 150 %).

