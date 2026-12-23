# Lot L4 — Logement : rapport de lot

Rédigé le 16 décembre 2026. Lot fait en un bloc à la demande du propriétaire (« de la même manière que le lot 3 fait le lot 4 »). Règles du bloc, reprises du lot L3 : décisions prises selon ma recommandation et notées D-92 et suivantes ; tests existants adaptés seulement là où la feuille de route le prévoit (T-LOG-14 : `test_phase2`, `test_etat`, `test_menages`, `test_run`) ; une série complète à la fin du lot. **Validé le 16 déc. 2026 par le propriétaire « tel quel », avec mes recommandations ; les points ouverts du lot sont traités au début du lot 5+** (§7).

Toutes les décisions, avec leur raison : `rapports/L4_DECISIONS.md` (D-92 A à D-126 A).

## 1. Ce que le lot devait faire

D'après la feuille de route (09, §7) et la spécification `05_03`, le lot L4 remplace le logement « en places » par de vrais logements :
- chaque immeuble a des logements typés (T1, T2-T3, T4-T5), chaque ménage logé a un bail et un loyer ;
- les baux sont révisés chaque mois, dans des bornes ;
- un ménage qui ne paie plus suit un parcours : difficulté, impayé, procédure, expulsion, puis relogement, foyer, hébergement chez un tiers ou rue ;
- l'aide au logement réduit le taux d'effort ;
- le choix du logement suit un score (loyer, qualité, trajet, quartier) ; la valeur foncière suit la tension du quartier ;
- les immeubles s'usent, surtout vides ; un immeuble abandonné puis condamné est évacué et démoli.

## 2. Les interventions

Chacune a son point de restauration `avant-…` et son étiquette git.

1. **I-04-01 — Logements typés et baux** (D-92 A à D-98 A ; commit 5ddf050).
   - Logements calculés d'après la géométrie et la génération, sans changer la capacité (± 3 %).
   - Bail signé à l'arrivée et au déménagement, au loyer de marché ; révision mensuelle bornée à ± 3 % (± 1 % en social) ; événement `loyer_modifie`.
   - Naissance, mise en couple, arrivée d'un conjoint seulement s'il y a la place.
   - Migration des sauvegardes, étape 7.
2. **I-04-02 — Parcours de précarité et foyers** (D-99 A à D-108 A ; commit 1b6a55b).
   - États Normal, Difficulté, Impayé, Procédure (30 jours), Expulsé, Hébergé, Rue.
   - Expulsion : relogement abordable, sinon foyer, sinon tiers, sinon rue ; la dette est effacée.
   - Aide au logement recalculée chaque jour, payée au grand livre (`aides_logement`).
   - Événements `menage_en_difficulte`, `sans_abri`, `expulsion_locative`.
   - Gestion, page Logement : « Parcours des ménages » et « Aides au logement ».
3. **I-04-03 — Choix du logement et valeur foncière** (D-109 A à D-115 A ; commit ffa60e6).
   - Choix au hasard pondéré par le score (logit) ; plafond du social par unité de consommation.
   - Valeur foncière × facteur de tension du quartier (0,85 à 1,15, lissé).
   - Demande résidentielle d'après les ménages en recherche et les logements vacants.
   - Chaque ménage fait ses comptes une fois par année démographique ; motifs de déménagement de `05_03` §C.6.
4. **I-04-04 — Usure, abandon, condamnation, démolition** (D-116 A à D-121 A ; commit 42dc036).
   - Usure par l'âge et par la vacance ; entretien des immeubles occupés à moitié au moins.
   - Événements `logement_degrade` (seuils 60, 40, 20 PV) et `demolition`.
   - Un foyer démoli renvoie ses hébergés au parcours.
5. **I-04-05 — Corrections de fin de lot** (D-122 A à D-126 A ; commit f1788bf), après la première série : voir §4.

## 3. Ce que le joueur voit changer depuis le lot L3

- **Loyers :** chaque ménage a son loyer ; il change à la fin du mois, de 3 % au plus. Un immeuble passé en social baisse ses loyers.
- **Ménages en difficulté :** un ménage qui perd son revenu passe en difficulté, puis en impayé, et après un mois de procédure il est expulsé. Le joueur voit ces étapes dans la page Logement de Gestion et dans le journal.
- **Sans-abri :** ce sont maintenant de vrais ménages, comptés dans la population. Un foyer d'hébergement les accueille s'il a de la place.
- **Aide au logement :** une nouvelle ligne de dépense au grand livre.
- **Valeur foncière :** elle monte dans les quartiers recherchés et baisse là où les logements restent vides.
- **Immeubles vides :** ils s'usent vite (environ 50 jours de vacance pour être abandonnés) ; le journal prévient à 60, 40 et 20 PV.
- **Croissance :** un peu plus lente qu'avant (un ménage cherche un logement de son type, D-98 A).

## 4. Conditions de livraison du lot

### Première série et corrections

La première série (code figé en d635b4d, étiquette `avant-serie-L4` ; journaux `journaux_L4/serie_1/`) a donné 21 tests sans échec et 16 avec des échecs. Les défauts du lot ont été corrigés dans I-04-05 :
- **sauvegarde automatique non déterministe** (`test_i0111`) : les baux d'une vieille sauvegarde étaient signés avec la valeur foncière de la ville chargée avant (D-122 A) ;
- **parcours de précarité presque jamais complet** (`test_i0402`) : les ménages en impayé quittaient la ville pour leur taux d'effort avant la procédure (D-123 A) ; le nombre de sans-abri avait un jour de retard (D-124 A) ;
- **coût de la fin de journée doublé** (171 ms dans `test_audit`, `test_i0204c` hors cible) : logements par type mémorisés (D-125 A), débordements non réessayés chaque jour (D-126 A), et une erreur qui faisait publier près de 2 000 événements `logement_degrade` par jour (bâtiment sans PV lu comme détruit) ;
- des erreurs dans les nouveaux tests du lot (`test_i0401`, `test_i0402`, `test_i0404`), corrigées : fin de mois lue après le jour traité, expulsions relevées dans le bus le jour même, usure mesurée seule (le marché remplissait l'immeuble vide du test).

### Série finale

Code figé en f1788bf (étiquette `avant-serie2-L4`), tests lancés un par un, sans affichage. Journaux : `journaux_L4/serie_2/` (résumé : `resume.txt`). **Série arrêtée par le propriétaire après 34 tests sur 37** : `test_phase3b`, `test_phase45` et `test_audit` n'ont pas tourné ici ; ils sont à faire sur le PC (`MENU_TESTS.bat`, choix « M » ou « 1 »).

**Tests du lot :**

| Test | Résultat |
|---|---|
| `test_i0401` (logements, baux) | 14 réussis, 0 échec |
| `test_i0402` (parcours, foyers) | 13 réussis, **1 échec** : T-LOG-01, effort 0,25 au lieu de plus de 0,33. Le ménage suivi a déménagé vers moins cher le jour même (motif « effort », règle juste) : le test doit choisir un ménage qui ne fait pas ses comptes ce jour-là (D-113 A). Défaut du test, pas encore corrigé. |
| `test_i0403` (choix, valeur foncière) | 9 réussis, 0 échec |
| `test_i0404` (usure, abandon) | 15 réussis, 0 échec |

**Tests existants sans échec (19) :** `test_i0303` 15, `test_i0304` 12, `test_i0305` 4, `test_socle` 15, `test_i0101` 10, `test_i0103` 15, `test_i0107` 9, `test_i0105` 22, `test_i0106` 23, `test_i0108` 35, `test_i0109` 20, `test_i0110` 8, `test_i0111` 25, `test_i0201` 24, `test_i0204c` 15, `test_etat`, `test_run`, `test_compat`, `test_menages` 20, `test_phase2` 18, `test_phase3` 19.

**Tests existants avec des échecs (10) :**

| Test | Échec | Cause |
|---|---|---|
| `test_i0204b` | D-33 : ville rechargée après une autre ville, écart au 4e jour (gestion, grand livre, argent, population) | **Défaut probable du lot** : un état non remis à zéro au chargement. Recharger la même ville deux fois donne le même résultat. Facteur de tension, mémoire des logements et tirage de précarité vérifiés : sains. Cause non trouvée ; sonde à faire. |
| `test_i0301` | T-ECO-13 : postes ouverts différents après rechargement | Connu (PC du propriétaire, L3b) : I-03-06, en attente d'accord. |
| `test_i0302` | T-ECO-11 : chômage vers 1 % au lieu de [3 ; 20] % | La ville « équilibrée » du test a 10 % de postes en trop ; elle grandit moins depuis L4 (D-98 A). |
| `test_i0102` | T-PERF-02 : une image de 48 ms | Étapes « budget » (2,8 ms) et « missions » (45 ms, ouverture d'un dilemme) dans la même image. Hors du lot, dépend du moment. |
| `test_i0104` | INV-02, INV-07 ; effectifs après chargement 4 229 / 4 226 | `invariants.gd` ne connaît pas les ménages sans agent ni la rue ; le test lit les effectifs 3 images après le chargement, pendant que des habitants arrivent. |
| `test_i0202` | T-DEM-10 : 0 ménage fusionné | Depuis D-109 A, deux ménages identiques sont rarement dans le même immeuble (§7). |
| `test_i0203` | plantage « Modulo by zero » | Le test cherche un immeuble d'au moins 20 habitants ; il n'y en a plus. |
| `test_i0204` | T-DEM-11 : aucun logement plein trouvé | Même cause : ménages plus dispersés. |
| `test_i0205` | D-50, INV-02, §K (plafond des départs atteint 2 jours sur 3) | D-50 : depuis D-104 A, une évacuation ne fait plus partir. INV-02 : compte hébergés et rue comme sans logement. §K : cause non établie. |

**Comparé à la première série :** `test_i0111`, `test_i0204c`, `test_i0401`, `test_i0404`, `test_phase2` passent maintenant ; `test_i0402` passe de 5 échecs à 1.

### Tests existants adaptés pendant le lot

Seulement là où la feuille de route le prévoit (T-LOG-14), avec justification et différentiel :
- `test_phase2` (`journaux_L4/tests_adaptes/test_phase2.diff`) : les invariants comptent toutes les personnes (agents et sans agent, pondérées) et ignorent les ménages à la rue ; tout ménage logé a un bail ; le passage en social met le loyer au loyer social de marché (au plus 60 % de l'ancien) au lieu de « −50 % » ; la recherche de logement est essayée avec deux revenus (le droit au social dépend du revenu par unité de consommation, D-110 A, et non plus du profil) ; la fermeture compte autant d'entrées au journal que d'entreprises fermées.
- `test_etat`, `test_menages`, `test_run` : aucune adaptation nécessaire (sans échec dans les deux séries).

Aucun autre test existant n'a été modifié.

## 5. Sauvegardes

Le format reste 11 ; les nouvelles données sont des clés facultatives :
- ménage : `hh_unit`, `hh_rent`, `hh_lease_day`, `hh_state`, `hh_since`, `hh_lodge` ;
- ville : facteurs de tension et recherches de la veille (D-111 A).

Migration étape 7 (I-04-01) : type de logement d'après la taille, loyer −1 (bail signé au chargement, après le recalcul des effets, D-122 A). Les anciens sans-abri deviennent des ménages d'une personne à la rue (D-108 A) : la population chargée augmente d'autant, ce que dit le rapport de chargement.

## 6. Décisions prises pendant le lot

Toutes dans `rapports/L4_DECISIONS.md`, avec leur raison :
- I-04-01 : D-92 A à D-98 A ;
- I-04-02 : D-99 A à D-108 A ;
- I-04-03 : D-109 A à D-115 A ;
- I-04-04 : D-116 A à D-121 A ;
- I-04-05 (corrections de fin de lot) : D-122 A à D-126 A.

## 7. Réserves et points ouverts

**À décider par le propriétaire :**
- **I-04-06 (proposée) — capacité des ménages.** Depuis le choix au logit (D-109 A), deux ménages identiques arrivent dans des immeubles différents : la fusion ne trouve presque plus rien (sonde `sonde_l4_fusion.gd` : 2 ménages fusionnables sur 1 544 sans agent, 351 si l'immeuble est ignoré). Au plafond de 20 000 ménages, les arrivées seront refusées. Recommandation : un ménage sans agent qui arrive rejoint un ménage identique là où il reste de la place, avant d'en créer un nouveau.
- **I-03-06** (lot L3) : sauvegarder les postes ouverts des entreprises. Toujours en attente.

**À corriger dans le lot (tests du lot ou code) :**
- `test_i0402` T-LOG-01 : choisir un ménage qui ne fait pas ses comptes le lendemain.
- `test_i0204b` : trouver l'état non remis à zéro au chargement (sonde), puis corriger.

**Tests existants à adapter, hors de la liste T-LOG-14** (votre accord est nécessaire ; rien n'est appliqué) :

| Test | Recommandation |
|---|---|
| `invariants.gd` (`test_i0102`, `test_i0104`) | INV-02 : accepter les ménages à la rue (bâtiment −1) et hébergés ; comparer Σ tailles à toutes les personnes. INV-07 : comparer la table des identifiants à toutes les personnes. |
| `test_i0104` | Lire les effectifs juste après le chargement, avant les images. |
| `test_i0205` | D-50 : attendre foyer, tiers ou rue au lieu d'un départ ; INV-02 local comme ci-dessus ; §K à étudier. |
| `test_i0302` | Ville équilibrée : démolir des locaux jusqu'à environ autant de postes que d'actifs. |
| `test_i0202`, `test_i0203`, `test_i0204` | Dépendent de la décision I-04-06 ; `test_i0203` doit au moins ne plus planter sans immeuble de 20 habitants. |

**Constats :**
- Coût de la fin de journée après les corrections : `test_audit` 89,6 ms à la vérification (171 ms à la première série, 83 ms en L3) ; à mesurer sur le PC.
- `test_i0102` T-PERF-02 : l'étape « missions » peut prendre 45 ms (dilemme) ; hors du lot.

## 8. Archive de fin de lot (décision P9-D2 A)

Archive de travail remise pour les tests sur le PC : `CITE-L4-tests.zip` (pas l'archive du lot). À la validation : étiquette `L4` sur le commit de ce rapport ; archive `CITE-L4.zip` tirée de l'étiquette (`git archive`), avec son empreinte SHA-256 notée dans `ETAT_CONTINUITE.md`.

### Après la validation (16 déc.)

Le propriétaire a validé le lot tel quel et regroupé les lots L5 à L9 en un seul lot « 5+ ». Les points ouverts de L4 (T-LOG-01 de `test_i0402`, `test_i0204b`, I-04-06, tests existants à adapter) sont repris au début du lot 5+ ; il a autorisé l'adaptation des tests existants hors de la liste de la feuille de route, avec justification et différentiel. I-03-06 reste en attente de son accord. Étiquette `L4`, archive `CITE-L4.zip` (empreinte dans `ETAT_CONTINUITE.md`).

