# CITÉ — Phase 5.2 : Économie et emploi

Rédigé le 9 décembre 2026. Base : révision 17, phases 1 à 4 et 5.1 validées.
- **5.1 (démographie)** : personnes avec identifiant, statut et date de naissance ; ménages pondérés ; 1 an démographique = 3 jours de jeu (P5.1-D1).
- **Architecture** : `registry`, `ledger`, `sim_clock`, bus d'événements.

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante.
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

**Temps.** L'économie garde le **mois de jeu** (30 jours) pour les comptes, les loyers et le budget. Les durées liées aux personnes (chômage de longue durée, formation) sont en **années démographiques** (3 jours).

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Entreprise | Clés du bâtiment : `et` (type), `ea` (activité), `ec` (trésorerie), `er`, `ek`, `ew` (`economy.on_day`, `economy.gd:160-210`) | L'entreprise **est** le bâtiment ; pas d'identifiant propre (ECO-01) |
| Création | `ensure` (`economy.gd:109`) : chaque bâtiment d'emploi reçoit une entreprise dès sa construction | Aucune décision selon la demande (ECO-03) |
| Faillite | `bankrupt` (`economy.gd:228`) : type retiré, activité 0,6, trésorerie neuve, `_degrade` | **Repreneur immédiat** (A5, ECO-04) |
| Effectif payé | `accounts` (`economy.gd:131`) : `emp = capacité × site × activité × (1 − _vacancy)` | **L'effectif payé n'est pas l'effectif réel** : c'est un taux de remplissage moyen de la ville, sans lien avec les personnes affectées au bâtiment |
| Postes | `_scan_dest` (`citizens.gd:730`) : `_posts[id] = capacité × site × activité` ; part des agents `_ind_share` (`_slots`, l. 766) | Postes anonymes (A4, ECO-06) |
| Embauche, licenciement | `_process_inner` (`citizens.gd:582-620`) : cible globale `jobs_target` ; embauche du chômeur au trajet le plus court parmi 4 tirages ; licenciement du plus éloigné | Décision de la ville, pas de l'entreprise (ECO-07, ECO-08) |
| Salaire | Ménage : `PROFILES[p].wage` (`households.gd:17-24`, utilisé l. 193) ; entreprise : `WAGE[kind]` (`economy.gd:26`) | **Deux salaires indépendants** (ECO-10) |
| Revenus du ménage | `households.compute` (`households.gd:183`) : salaires du profil, `AID_UNEMP`, `PENSION`, `AID_CHILD`, plancher `AID_MIN` | Les aides ne sont pas imputées à la ville (SER-10) |
| Dépenses du ménage | Seul le loyer, via le taux d'effort (`effort`, `households.gd:178`) | ECO-12 absent ; pas d'épargne ni de dette (ECO-13) |
| Demande | Commerce : clientèle `customers` et revenu médian ; bureaux : diplômés ; industrie : `_goods_need / _goods` ; agriculture : eau (`accounts`, `economy.gd:136-147`) | Agrégée ; pas de flux de dépense ménage → commerce (ECO-14) |
| Impôt des entreprises | `_business_tax` (`city_life.gd:166`) : surface × étages × foncier × taux × activité | Indépendant du chiffre d'affaires réel |
| Chômage | `_unemployment = 1 − employés / actifs` (`city_life.gd:83`) ; `_q_unemp` par quartier (`city_data.gd:852`) | Correct en agrégat |
| Tests | test_phase2 (18 / 18, entreprises), test_phase3 (19 / 19, employeurs), test_phase45 | — |

---

## B. Objectifs fonctionnels

1. **Entreprise = entité** avec identifiant stable, rattachée à un **local** (bâtiment). Un local peut être vacant (D2 : statut d'occupation).
2. **Postes reliés aux personnes.** Un poste a au plus un titulaire. L'effectif payé par l'entreprise = ses titulaires réels.
3. **Un seul salaire.** Celui que verse l'entreprise est celui que reçoit le ménage (ECO-10).
4. **Embauches et licenciements décidés par les entreprises**, selon leur rentabilité. Les chômeurs cherchent selon leur qualification et leur temps de trajet.
5. **Budget complet du ménage** : revenus (salaires, pensions, aides), dépenses (loyer, alimentation, énergie, transport, santé, éducation, loisirs), épargne, dette, impayés.
6. **Dépenses des ménages = chiffre d'affaires des commerces** de leur quartier et des quartiers proches (ECO-14).
7. **Cycle de vie des entreprises** : ouverture selon la demande, croissance, réduction, fermeture avec local vacant, puis reprise différée.
8. **Fiscalité** fondée sur l'activité réelle, encaissée par le grand livre.
9. **Aucun effet appliqué deux fois** (cahier des charges §3) : chaque changement d'emploi ou de revenu a un seul écrivain et un seul événement.

---

## C. Règles de simulation

### C.1 Entreprises

| Règle | Contenu |
|---|---|
| Identité | `fid` (registre), secteur (`kind` 2 commerce, 3 bureaux, 4 industrie, 5 agriculture, comme `economy.is_business`, `economy.gd:63`), type (`TYPES`, `economy.gd:18`), local (`bld`), date d'ouverture, état (ouverte, en difficulté, fermée) |
| Capacité | Postes maximum = `capacity(b)` existant (`economy.gd:68`) ; postes **ouverts** = capacité × activité `ea` (`ACT_MIN` à 1, `economy.gd:31-32`) |
| Comptes quotidiens | Recettes et charges du jour = 1/30 des montants mensuels (comme aujourd'hui, `economy.gd:194`) |
| Croissance, réduction | La marge pilote `ea` (règle existante `ea += marge × 0,05`, l. 197-198). Des postes s'ouvrent (offres) ou se ferment (licenciements, §C.4) |
| Fermeture | Trésorerie < `CASH_FAIL` × charges mensuelles (−0,5 mois, `economy.gd:34`) pendant **2 jours consécutifs** [PI] → fermeture (§C.6) |

### C.2 Postes et qualifications [DÉC P5.2-D1, P5.2-D2]

- **Trois niveaux de qualification** (personne et poste) : 0 sans diplôme, 1 qualifié, 2 supérieur.
- **Postes regroupés par type** : un groupe = (entreprise, niveau). Il porte :
  - le nombre de postes ouverts ;
  - le salaire ;
  - les horaires, reprenant les heures de départ actuelles (`_start`, `citizens.gd:71`) ;
  - le lieu (le local).
- **Un titulaire occupe un poste.** Une personne d'un ménage pondéré de poids `w` occupe `w` postes. La règle « un poste, un titulaire » reste vraie au niveau des personnes réelles représentées : Σ poids des titulaires ≤ postes ouverts, contrôlé par un test.
- **Répartition des niveaux par secteur** [PI] :

| Secteur | Niveau 0 | Niveau 1 | Niveau 2 |
|---|---|---|---|
| Commerce (2) | 55 % | 35 % | 10 % |
| Bureaux (3) | 5 % | 45 % | 50 % |
| Industrie (4) | 40 % | 45 % | 15 % (usine technologique : 15 / 50 / 35) |
| Agriculture (5) | 70 % | 25 % | 5 % |

- **Qualification d'une personne :**
  - **À l'arrivée**, selon le profil [PI] :
    - modeste : 60 / 35 / 5 ;
    - intermédiaire : 15 / 60 / 25 ;
    - aisé : 5 / 30 / 65 ;
    - étudiant : passe au niveau 1 ou 2 à la fin des études.
  - **Pour une personne née en ville**, à 18 ans, selon la couverture scolaire de son quartier (`_cov`, conçu en 5.4) ; puis à 25 ans pour les étudiants.

### C.3 Salaires

- **Salaire mensuel net d'un poste** : `WAGE[kind] × NIV[niveau] × GEN[génération du local]` [PI]
  - `WAGE` reprend `economy.gd:26` (commerce 1 600, bureaux 2 600, industrie 2 000, agriculture 1 400 €) ;
  - `NIV` = 0,8 / 1,0 / 1,5 ;
  - `GEN` = 1 ; 1,05 ; 1,1 selon la génération du bâtiment.
- **Cible d'équilibrage :** salaire net médian de la ville proche de **2 200 € par mois** pour une population active comparable à la France. L'Insee donne environ 2 190 € nets par mois en équivalent temps plein dans le privé en 2024.
- **Coût pour l'entreprise** = salaire × (1 + `CHARGES` = 0,45 [PI]). Les charges sont des cotisations nationales : elles **ne vont pas** au budget de la ville.
- **Le ménage reçoit exactement le salaire net du poste.** `PROFILES[p].wage` ne sert plus qu'à estimer le revenu d'un ménage arrivant (`estimate_income`, `households.gd:167`).
- **Révision des salaires** : à chaque clôture de mois, ± 2 % au plus [PI] selon la tension du secteur (offres non pourvues ÷ chômeurs qualifiés). Publie `salaire_modifie`.

### C.4 Recrutement et licenciement

- **Recrutement**, chaque jour, pour chaque groupe de postes avec des offres :
  - au plus `max(1, 10 % des postes ouverts)` embauches par jour et par entreprise [PI] ;
  - candidats = chômeurs et étudiants en fin d'études du niveau requis, ou d'un niveau supérieur, alors payés au niveau du poste ;
  - score = `−temps de trajet` (durée existante `_minutes`, `citizens.gd:786`) `− 30 min × (niveau personne − niveau poste)` [PI] ;
  - recherche bornée : 12 tirages par offre, comme `_assign` aujourd'hui (`citizens.gd:816`) ;
  - trajet maximal accepté : 60 min [PI].
- **Licenciement** :
  - quand `ea` baisse et que les titulaires dépassent les postes ouverts, l'entreprise licencie le dernier embauché ;
  - même chose quand le local perd électricité ou eau plus de 2 jours, chantier compris (`_site_factor`, `economy.gd:118`).
  - Publie `licenciement`.
- **Démission** : un titulaire dont le trajet dépasse 60 min après un déménagement quitte son poste et cherche plus près.
- **Retraite, décès, blessure** (5.1) : le poste est libéré au passage à `RETIRE_AGE` ou au décès. Une blessure grave (`hurt_until`) suspend le travail sans libérer le poste.

### C.5 Budget du ménage

- **Revenu mensuel** = Σ salaires des titulaires + pensions + aides.
  - Les aides gardent les montants existants (`AID_UNEMP`, `AID_CHILD`, `AID_MIN`, `PENSION`, `households.gd:25-28`).
  - **Elles sont payées par le grand livre** : catégorie « aides sociales ». La part municipale exacte relève de 5.4.
- **Unités de consommation** : 1 pour le premier adulte, 0,5 par autre personne de 14 ans ou plus, 0,3 par enfant de moins de 14 ans. C'est l'échelle de l'OCDE modifiée, utilisée par l'Insee.
- **Dépenses mensuelles** [PI] :

| Poste | Règle | Destinataire |
|---|---|---|
| Loyer | `rent` existant (`households.gd:46`) | Propriétaire (hors ville) ; logement social : ville (5.3) |
| Alimentation | `max(250 € × UC, 14 % du revenu)` | Commerces « Alimentation » |
| Énergie | `60 € × UC` × facteur du logement (5.3, 5.7) | Hors ville (fournisseur) ; part réseau municipal en 5.4 |
| Transport | Selon le mode habituel : voiture 180 €, transport en commun 40 €, deux-roues ou marche 15 € par personne qui se déplace | Hors ville ; bus : recettes du réseau (5.5) |
| Santé | `25 € × personnes`, × 2 pour les plus de 75 ans | Hors ville |
| Éducation | `20 € × élèves` | Hors ville |
| Loisirs et biens | `max(0, 35 % du reste à vivre)` | Commerces « Mode », « Restauration », « Électronique », « Services », loisirs |

- **Reste à vivre** = revenu − dépenses obligatoires (loyer, alimentation, énergie, transport, santé, éducation).
- **Épargne** :
  - reste après loisirs ≥ 0 : l'épargne augmente ;
  - reste négatif : l'épargne paie ;
  - épargne épuisée : **dette**, puis **impayés**.
- **Impayés** : dette > 2 mois de loyer [PI] → `budget_menace` ; la suite (impayé de loyer, expulsion) est conçue en 5.3.

### C.6 Fermeture et reprise

1. **Fermeture** : tous les titulaires sont licenciés (`licenciement` avec `cause` = la fermeture) ; l'entreprise passe à l'état fermée et le local devient **vacant** (D2, `city_life.set_occupancy`, architecture §7.5) ; les stocks sont soldés (§C.8) ; publie `entreprise_fermee`.
2. **Le local ne se dégrade plus par la faillite.** L'appel `game._degrade(id)` (`economy.gd:240`) est retiré. La vacance prolongée use le bâtiment par la règle d'usure de D2 (5.3).
3. **Reprise** : un local vacant peut accueillir une nouvelle entreprise après `REOPEN_MIN` = 2 jours [PI], avec une probabilité quotidienne `0,15 × indice de demande du secteur dans le quartier` [PI] (§C.7). Publie `entreprise_ouverte`.

### C.7 Création d'entreprises

- **Indice de demande** par secteur et par quartier, recalculé chaque jour [PI] :
  - commerce : dépenses des ménages du quartier et des quartiers voisins (§C.5) ÷ chiffre d'affaires des commerces existants ;
  - bureaux : actifs de niveau 2 dans un rayon de 30 min ÷ postes de niveau 2 existants ;
  - industrie : demande de biens (`_goods_need`) ÷ production ;
  - agriculture : demande d'alimentation ÷ production locale.
- **Bâtiment neuf** (zone construite, `_spawn_one`, `city_build.gd:621`) : il ouvre avec une entreprise si l'indice > 0,8 ; sinon il reste vacant, et la reprise s'applique (§C.6).
- Cela remplace l'ouverture systématique d'`ensure` (`economy.gd:109`).

### C.8 Production, stocks et prix (niveau simple) [DÉC P5.2-D3]

- **Stocks au niveau de la ville, par secteur** : biens industriels et alimentation.
  - Ils prolongent les agrégats existants `_goods`, `_food`, `_trade_net` (`city_life.gd:71, 64, 131`).
  - La production des entreprises s'ajoute au stock ; les achats des commerces le consomment.
  - L'excédent est exporté (recette des entreprises) ; le déficit est importé (coût plus élevé pour les commerces).
- **Indice de prix** par secteur, borné entre 0,8 et 1,2, qui se déplace d'au plus 1 % par jour vers `demande ÷ offre` [PI]. Ces amortisseurs évitent les spirales demandées par le cahier des charges §3.
- Les camions de livraison existants (`fleet.deliveries`) restent visuels ; ils pourront être reliés aux flux de stock plus tard (P3).

### C.9 Fiscalité économique

- **Impôt des entreprises** = `taux[kind] ÷ 100 × chiffre d'affaires × 0,35` [PI]. Le facteur 0,35 approche la valeur ajoutée.
- Le taux par zone existe déjà : `_tax`, entre 0 et 25, modifié par `_change_tax`.
- L'impôt est encaissé par `ledger.post("impots_entreprises", …)` à la clôture du mois.
- Il remplace la formule fondée sur la surface de `_business_tax` (`city_life.gd:166`). Le contrôle de cohérence : à activité normale, la recette doit rester du même ordre qu'aujourd'hui, à ± 30 %, au moment de la bascule (test T-ECO-12).

---

## D. Données nécessaires

| Donnée | Niveau | Type | Nouveau ? |
|---|---|---|---|
| `fid`, `bld`, `kind`, `type`, `opened`, `state` | entreprise | int32, uint8 | oui (remplace `et` sur le bâtiment) |
| `cash`, `act` | entreprise | float | non (`ec`, `ea` déplacés) |
| `rev_m`, `cost_m`, `wages_m`, `tax_m` | entreprise, mois en cours | float | partiellement (`er`, `ek`) |
| Groupes de postes : `open[3]`, `wage[3]`, `held_w[3]` | entreprise × niveau | int, float | oui |
| `staff` | entreprise | liste de `pid` (ordre d'embauche) | oui |
| `occ` | bâtiment (local) | statut d'occupation (D2) | oui (architecture) |
| `skill` | personne | uint8 0–2 | oui |
| `work`, `post_level`, `hired_on` | personne | `fid` (int32), uint8, int32 | `work` existe (id de bâtiment) ; il devient `fid` |
| `savings`, `debt`, `arrears_m` | ménage | float, float, uint8 | oui |
| `spend[7]` | ménage, mois en cours | float | oui (non sauvegardé, recalculé) |
| Indice de demande | secteur × quartier | float | oui (recalculé) |
| Stocks, prix | secteur, ville | float | oui |

---

## E. Structures et identifiants

- **Entreprises** : tableau associatif `firms` (`fid` → dictionnaire court) dans `economy.gd`. Volume = nombre de locaux d'emploi, de quelques centaines à environ 2 000. Le bâtiment garde `b.firm = fid`, ou −1 s'il est vacant.
- **Groupes de postes** : 3 par entreprise, dans le dictionnaire de l'entreprise.
- **Personnes** (5.1) : `work = fid`, `post_level`. La table `pid → indice` permet de retrouver un titulaire depuis `staff`.
- **Ménages** : colonnes `savings`, `debt`, `arrears_m` ajoutées à `households.gd`.
- **Écoles** : les élèves continuent d'utiliser `_work` vers un bâtiment d'école (`_school_ids`, `citizens.gd:730`). Ce n'est pas un poste d'entreprise. La séparation `work_fid` (emploi) / `school_bld` (école) supprime l'ambiguïté actuelle de `_work` (« employeur ou école »).

---

## F. Algorithmes et calculs

### F.1 Cadences (horloge, ordre quotidien de l'architecture §6.2)

| Traitement | Cadence | Priorité |
|---|---|---|
| Comptes des entreprises, `ea`, ouverture et fermeture des postes, licenciements | Jour | 20 (`economy.on_day`) |
| Recrutement (offres → chômeurs) | Jour, après les licenciements | 25 (nouveau, dans `economy.on_day`) |
| Revenus, dépenses, épargne, dette des ménages | Jour (1/30 du mois) | 30 (`citizens.on_day` → `households.compute`) |
| Dépenses → chiffre d'affaires des commerces | Jour | 30, transmis à l'entreprise pour le jour suivant |
| Indices de demande, ouvertures, reprises | Jour | 20 (lus du jour précédent) |
| Stocks et prix | Jour | 20 |
| Salaires (révision), impôts, clôture des comptes | Mois | Clôture mensuelle |

Les recettes des commerces viennent des dépenses de la **veille**. L'ordre est ainsi fixe et sans boucle dans la même journée : aucun effet n'est appliqué deux fois.

### F.2 Comptes d'une entreprise (jour)

```
emp ← Σ held_w (titulaires réels, pondérés)          # et non plus capacité × (1 − _vacancy)
prod ← emp × PROD[kind] × facteur_type × facteur_site # PROD existant (economy.gd:29)
recettes ← commerce : part des dépenses des ménages captée (§F.3)
           autres : prod × indice_demande × prix_secteur
charges ← Σ salaires × (1 + CHARGES) + loyer du local (existant, l. 151-153)
          + énergie + achats (commerce : biens au prix du secteur)
cash += (recettes − charges) / 30
marge → ea (règle existante) → postes ouverts → offres ou licenciements
```

### F.3 Captation des dépenses par les commerces

- Chaque jour, les dépenses d'alimentation et de loisirs d'un quartier sont réparties entre les commerces du bon type dans le quartier et les 8 quartiers voisins.
- Le poids d'un commerce = `capacité × activité ÷ (1 + distance en quartiers)`.
- La clientèle actuelle (`customers`, lue dans `accounts`, `economy.gd:140`) devient la **part captée**, et non plus une estimation.

### F.4 Coût estimé

- Entreprises : environ 2 000 au plus, chacune en O(1) par jour.
- Recrutement : au plus 10 % des postes par jour, 12 tirages chacun.
- Captation : 64 quartiers × 9 voisins × commerces du quartier.
- **Cible** : ≤ 3 ms par jour, à mesurer en phase 7. Comparaison : `economy.on_day` est déjà mesuré par `_prof_add("entreprises (jour)")`, `economy.gd:224`.

---

## G. Fonctions existantes à modifier

| Fonction | Fichier:ligne | Modification |
|---|---|---|
| `ensure` | `economy.gd:109` | Crée une entreprise (`fid`) **seulement** selon §C.7 ; sinon le local est vacant |
| `accounts` | `economy.gd:131` | Effectif réel (`held_w`) ; recettes du commerce captées ; charges réelles (§F.2) |
| `on_day` | `economy.gd:160` | Boucle sur `firms` ; postes, licenciements, recrutement, fermeture après 2 jours ; plus d'appel à `_degrade` |
| `bankrupt` | `economy.gd:228` | Devient `close_firm(fid)` (§C.6) : pas de repreneur immédiat |
| `capacity`, `activity` | `economy.gd:68, 78` | Inchangées (capacité du local) ; `activity` lit l'entreprise et non plus `b.ea` |
| `_business_tax` | `city_life.gd:166` | Assise sur le chiffre d'affaires (§C.9) ; encaissement par le grand livre |
| `_compute_stats` | `city_life.gd:8` | `_jobs` = Σ postes ouverts ; `_unemployment`, `_vacancy` à partir des personnes et des postes |
| `_process_inner`, section 3 | `citizens.gd:582-620` | Suppression de `jobs_target` global et de la répartition agents / groupes : le recrutement est fait par `economy` |
| `_assign`, `_unassign` | `citizens.gd:816, 844` | Séparer école (`school_bld`) et emploi (`work_fid`) ; l'emploi est attribué par l'entreprise |
| `_scan_dest`, `_slots` | `citizens.gd:730, 766` | `_posts` lit les groupes de postes ; `_ind_share` disparaît |
| `_check_work` | `citizens.gd:1033` | Contrôle de cohérence (Σ poids ≤ postes) au lieu d'un licenciement implicite |
| `workers_at` | `citizens.gd:1072` | = `held_w` de l'entreprise du local |
| `households.compute` | `households.gd:183` | Salaires réels, budget complet (§C.5), aides via le grand livre |
| `households.effort` | `households.gd:178` | Inchangée (loyer ÷ revenu) ; complétée par le reste à vivre |
| `load_building` | `economy.gd:244` | Migration v10 → v11 (§L) |

---

## H. Nouveaux fichiers

**Aucun.**
- Entreprises, postes, recrutement, stocks et prix vont dans **`economy.gd`** (249 lignes aujourd'hui).
- Le budget des ménages va dans **`households.gd`**.
- Si `economy.gd` dépasse environ 900 lignes, une séparation en `firms.gd` / `labour.gd` sera proposée en phase 9, avec justification.

---

## I. Interactions avec les autres systèmes

| Système | Sens | Échange |
|---|---|---|
| Démographie (5.1) | ← | Entrées dans la vie active (18 et 25 ans), retraites, décès, blessures ; chômage de longue durée (`unemp_since`) |
| Démographie (5.1) | → | Chômage de longue durée → motif de départ ; revenu → probabilité de naissance (`f_revenu`) |
| Logement (5.3) | ↔ | Loyer dans le budget ; impayés → procédure ; locaux vacants (D2) ; foncier dans le loyer des locaux |
| Services (5.4) | ↔ | Aides (montants, éligibilité, budget municipal) ; éducation → qualification ; électricité et eau → site |
| Mobilité (5.5) | ↔ | Temps de trajet dans le recrutement ; dépense de transport ; recettes du bus ; livraisons |
| Vie sociale (5.6) | → | Chômage, dette, impayés → précarité, délinquance, cohésion |
| Environnement (5.7) | ↔ | Industrie → pollution ; facteur énergie |
| Gouvernance (5.8) | ↔ | Taux d'impôt par zone (`_tax`) ; recettes fiscales ; subventions éventuelles |
| Grand livre | → | Impôts des entreprises, aides sociales, recettes du réseau de bus |

---

## J. Événements déclencheurs

Format de l'architecture §5.2. Les événements par personne alimentent les compteurs et la chaîne `cause`. Le journal les **regroupe** par jour (`begin_batch` / `end_batch`, `events.gd:93-97`).

| Cahier des charges | `kind` | `ids` | `vals` |
|---|---|---|---|
| CompanyOpened | `entreprise_ouverte` (remplace `entreprise`, `events.gd:18-36`) | `fid`, `bld` | secteur, type |
| JobVacancyCreated | `offres` (un par entreprise et par jour, non par poste) | `fid` | niveau, nombre |
| CitizenEmployed | `embauche` | `pid`, `fid`, `hid` | niveau, salaire, trajet |
| CitizenUnemployed | `licenciement` | `pid`, `fid`, `hid` | motif : réduction, fermeture, réseau, démission |
| WageChanged | `salaire_modifie` | `fid` ou secteur | ancien, nouveau |
| CompanyClosed | `entreprise_fermee` (remplace `faillite`) | `fid`, `bld` | emplois perdus |
| HouseholdBudgetAtRisk | `budget_menace` | `hid`, `bld` | dette, mois de loyer dus |

---

## K. Conséquences immédiates et différées

Ce scénario est le test d'acceptation du cahier des charges §3.

| Étape | Immédiat (même jour) | Différé |
|---|---|---|
| Fermeture d'une entreprise | Titulaires licenciés ; local vacant ; stocks soldés | — |
| Licenciement | `work = −1` ; statut chômeur ; `unemp_since` | Recherche d'emploi les jours suivants |
| Baisse de revenu du ménage | Recalcul le jour même (`households.compute`) ; aide chômage | Dépenses de loisirs en baisse → recettes des commerces du quartier en baisse le **lendemain** |
| Baisse de la demande locale | — | `ea` des commerces en baisse → moins d'offres, licenciements possibles (effet en chaîne amorti par `ea ± 5 % × marge`) |
| Épargne épuisée | `budget_menace` | Impayés (5.3) ; départ si chômage de longue durée (5.1) |
| Recettes municipales | — | Impôt des entreprises du mois en baisse ; aides en hausse (grand livre) |
| Reprise du local | — | Après 2 jours au moins, selon la demande du quartier |

**Garde-fous** [PI] :
- `ea` varie au plus de 1,5 % par jour (la règle existante, avec une marge bornée à ± 0,3) ;
- licenciements limités à 20 % des titulaires par jour, sauf en cas de fermeture ;
- prix bornés et amortis ;
- recrutement plafonné.

---

## L. Sauvegardes et migrations

- **Version 11**, section `economy` :
  - entreprises (`fid`, `bld` par identifiant stable, `kind`, `type`, `opened`, `state`, `cash`, `act`, groupes de postes avec `open` et `wage`) ;
  - stocks et prix ;
  - mois en cours.
  - Personnes : `skill`, `work` (`fid`), `post_level`, `hired_on`. Ménages : `savings`, `debt`, `arrears_m`.
- **Recalculé, non sauvegardé :** `held_w` et `staff` (reconstruits à partir des personnes), dépenses du jour, indices de demande.
- **Migration v10 → v11** :
  1. pour chaque bâtiment d'emploi ayant `et` : créer une entreprise (`fid`), y reporter `et`, `ea`, `ec` (`load_building`, `economy.gd:244`) ;
  2. bâtiment sans `et` : local vacant ;
  3. personnes employées (`_job` = 1, `work` = id de bâtiment) : `work` = `fid` de l'entreprise du bâtiment ; niveau = celui du poste le plus bas disponible, sinon 0 ;
  4. `skill` tiré selon le profil du ménage (§C.2), graine fixe ;
  5. ménages : `savings` = 1 mois de revenu, `debt` = 0 ;
  6. si un bâtiment a plus de titulaires que de postes, les surnuméraires deviennent chômeurs, avec une ligne dans le rapport de migration.

---

## M. Interfaces et indicateurs

| Indicateur (cahier des charges §3) | Formule | Où |
|---|---|---|
| Taux de chômage (ville, quartier) | chômeurs ÷ (occupés + chômeurs), pondérés | Gestion (existant), vue chômage par quartier (existant) |
| Emplois vacants | Σ (postes ouverts − `held_w`) par niveau | Gestion, Économie |
| Salaire médian | médiane pondérée des salaires des titulaires | Gestion |
| Revenu disponible | revenu − impôts directs (nuls à ce stade) | Gestion, Ménages |
| Pouvoir d'achat indicatif | reste à vivre médian par UC ÷ indice des prix | Gestion |
| Créations, fermetures | comptes de `entreprise_ouverte` et `entreprise_fermee` | Gestion, résumé hebdomadaire |
| Recettes fiscales | grand livre, « impôts des entreprises » | Gestion, Budget |
| Ménages en difficulté | part avec dette > 0, part avec `budget_menace` | Gestion, Ménages |
| Fiche d'un local | entreprise, effectif réel / postes, salaires, trésorerie, état ; « Local vacant depuis N jours » | Fiche (existante, enrichie) |

---

## N. Tests et critères d'acceptation

Ce sont des tests **proposés**, non exécutés dans cette phase. Le fichier prévu est `outils/tests/test_economie.gd` (nouveau, phase 8).

| ID | Test | Critère vérifiable |
|---|---|---|
| T-ECO-01 | **Une entreprise ferme** | Tous ses titulaires ont `work = −1`, statut chômeur, un événement `licenciement` avec `cause` = la fermeture ; local `occ` = vacant |
| T-ECO-02 | **Revenus et dépenses changent** | Le jour même, le revenu du ménage = ancien − salaire + aide chômage, au centime près |
| T-ECO-03 | **La demande locale peut diminuer** | Le lendemain, les recettes des commerces du quartier baissent du montant des loisirs perdus (± 5 %) |
| T-ECO-04 | **Recettes municipales** | À la clôture du mois, grand livre : impôts des entreprises en baisse, aides en hausse, de montants cohérents |
| T-ECO-05 | **Aucun effet appliqué deux fois** | Après une fermeture : un seul `licenciement` par titulaire ; un seul `entreprise_fermee` ; Σ écritures du grand livre = variation de solde |
| T-ECO-06 | Un poste, un titulaire | Chaque jour : Σ poids des titulaires ≤ postes ouverts, pour chaque entreprise et chaque niveau |
| T-ECO-07 | Salaire unique | Pour chaque titulaire : salaire reçu par le ménage = salaire versé par l'entreprise |
| T-ECO-08 | Effectif payé réel | Masse salariale de l'entreprise = Σ salaires de ses titulaires × (1 + `CHARGES`) |
| T-ECO-09 | Reprise différée | Aucun local fermé ne rouvre avant 2 jours ; rouverture plus probable dans un quartier à forte demande |
| T-ECO-10 | Qualification | Aucun titulaire n'a une qualification inférieure à celle de son poste |
| T-ECO-11 | Stabilité | Ville de référence sur 120 jours sans action du joueur : chômage entre 3 et 20 %, pas d'oscillation de période inférieure à 10 jours d'amplitude supérieure à 5 points ; prix dans [0,8 ; 1,2] |
| T-ECO-12 | Fiscalité | Au basculement, recette mensuelle des entreprises = ancienne formule ± 30 % |
| T-ECO-13 | Sauvegarde | Après rechargement : mêmes `fid`, postes, titulaires, salaires, trésoreries, épargnes |
| T-ECO-14 | Migration v10 → v11 | Emplacement 3 chargé ; une entreprise par bâtiment qui avait `et` ; aucun titulaire en surnombre non signalé |
| T-ECO-15 | Performance | `economy.on_day` ≤ 3 ms à 2 000 entreprises et 10 000 agents |
| T-ECO-16 | Non-régression | test_phase2, test_phase3, test_menages, test_run restent verts, ou sont mis à jour avec justification quand ils testent l'ancien comportement (repreneur immédiat) |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Spirale récessive (fermetures → chômage → baisse de demande → fermetures) | Ville qui s'effondre | `ea` amorti ; licenciements plafonnés ; aides chômage qui soutiennent la consommation ; prix bornés ; test T-ECO-11 |
| Changement d'équilibre par rapport à la révision 17 | Joueurs surpris ; tests existants à revoir | Calibrage de `WAGE`, `PROD` et des dépenses ; bascule avec contrôle de recettes (T-ECO-12) |
| Ménages pondérés et postes | Embauche « en bloc » de `w` personnes | Un ménage pondéré n'est embauché que si `w` postes sont libres ; sinon détachement de copies (5.1, §E.2) |
| Coût de la captation | À-coups | Quartiers (64) et non bâtiments ; calcul quotidien unique |
| Échelle des temps | Une carrière dure environ 138 jours de jeu, et un mois de comptes environ 10 ans de vie | Assumé (P5.1-D1) ; les comptes restent mensuels |

**Limites.**
- Le contenu des aides (éligibilité, part municipale), du logement (impayés, expulsions) et de l'éducation (qualifications) est seulement branché ici. Il relève de 5.3 et 5.4.
- Aucun calcul n'a été exécuté dans cette phase.

**Source de l'ordre de grandeur des salaires** (consultée le 9 déc. 2026) : Insee, salaires dans le secteur privé en 2024, https://www.insee.fr/fr/statistiques/8657156

---

## P. Points de décision

**Décidé le 9 décembre 2026 : recommandations retenues pour P5.2-D1 à P5.2-D4.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P5.2-D1** | Représentation des postes | A : groupes de postes par (entreprise, niveau), un titulaire = un poste réel, ménages pondérés = `w` postes ; B : un enregistrement par poste (jusqu'à plusieurs dizaines de milliers) | **A** : même règle « un poste, un titulaire », coût et sauvegarde bien plus légers |
| **P5.2-D2** | Qualifications | A : 3 niveaux (sans diplôme, qualifié, supérieur) ; B : métiers détaillés | **A** : suffisant pour l'appariement et l'éducation ; des métiers pourront s'ajouter plus tard |
| **P5.2-D3** | Stocks et prix | A : stocks et indices de prix par secteur au niveau de la ville, bornés et amortis ; B : stocks par entreprise | **A** : couvre production, échanges et prix sans coût par entreprise ; B reste possible (P3) |
| **P5.2-D4** | Faillite et dégradation du local | A : la faillite rend le local vacant, sans dégradation directe (l'usure vient ensuite de la vacance, 5.3) ; B : garder un cran de dégradation immédiat | **A** : conforme à D2 (état physique ≠ occupation) |
