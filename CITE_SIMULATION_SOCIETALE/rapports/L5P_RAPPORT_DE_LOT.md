# Lot 5+ — Services, mobilité, vie sociale, environnement, gouvernance, stabilisation : rapport de lot

Rédigé le 19 décembre 2026. Lot fait en un bloc à la demande du propriétaire (« regroupe les lots 5,
6, 7, 8, 9 pour en faire un seul, le lot 5+, et de la même manière que le lot 4 fait le lot 5+ »).
Règles du bloc : décisions prises selon ma recommandation et notées D-127 et suivantes ; tests
existants adaptés avec justification et différentiel (`journaux_L5P/tests_adaptes/`), accord du
16 déc. ; I-09-03 et I-09-04 préparés ici, mesure finale sur le PC du propriétaire ; une série
complète à la fin du bloc. **Rien n'est validé tant que le propriétaire ne l'a pas dit.**

Toutes les décisions, avec leur raison : `rapports/L5P_DECISIONS.md` (D-127 A à D-279 A).

## 1. Ce que le lot devait faire

D'après la feuille de route (09, §4 à §7 pour les anciens lots L5 à L9) et les spécifications
`05_04` à `05_08` et `07_02` :
- **services publics** : accès par la route, institutions avec effectifs et files, santé
  individuelle, programmes d'aide, pannes des réseaux ;
- **mobilité** : voiture des ménages et choix du mode, lignes de bus, congestion par quartier,
  logistique ;
- **vie sociale et environnement** : satisfaction en sept dimensions, liens et plaintes,
  équipements sociaux, climat simulé, air et bruit persistants, épisodes extrêmes ;
- **gouvernance** : budget en sections, politiques et dilemmes, administration, opinion,
  participation, crises, tutelle, fin de partie, élections ;
- **stabilisation** : rattrapage d'absence, simulation longue, performances, version candidate.

## 2. Les interventions

Chacune a son point de restauration `avant-…` et son étiquette git.

| Intervention | Décisions | Commit |
|---|---|---|
| I-05-00 Points ouverts du lot L4, tests existants | D-127 à D-129 | bc2d4f6 |
| I-05-01 Accès aux services par la route | D-130 à D-134 | 2b301c6 |
| I-05-02 Institutions, effectifs, files d'attente | D-135 à D-145 | 79c360a |
| I-05-03 Santé individuelle et malaises | D-146 à D-154 | 977630e |
| I-05-04 Programmes d'aide | D-155 à D-161 | 3889e71 |
| I-05-05 Pannes des réseaux, secours plafonnés | D-162 à D-167 | cbf6484 |
| I-06-01 Voitures des ménages, choix du mode | D-168 à D-174 | 40b6d09 |
| I-06-02 Lignes de bus | D-175 à D-180 | a976cae |
| I-06-03 Congestion par quartier, nouveaux motifs | D-181 à D-185 | 1373be5 |
| I-06-04 Logistique reliée aux stocks | D-186 à D-191 | cdd3cf1 |
| I-07-01 Satisfaction en sept dimensions | D-192 à D-195 | 7a4f086 |
| I-07-02 Liens, préférences, plaintes, tensions | D-196 à D-203 | 558ee3d |
| I-07-03 Bibliothèque, salle des fêtes, associations | D-204 à D-209 | f0a7396 (+ d121dc7) |
| I-07-04 Climat simulé | D-210 à D-215 | 27e46c9 |
| I-07-05 Air persistant, bruit, sols, eau, stress | D-216 à D-223 | b4b1ec2 |
| I-07-06 Épisodes extrêmes, exposition | D-224 à D-229 | c185c8c |
| I-08-01 Budget en sections, tranches, fiscalité différée | D-230 à D-235 | a034a0d |
| I-08-02 Politiques municipales et dilemmes | D-236 à D-243 | 6f9f990 |
| I-08-03 Administration, opinion, crises, tutelle, fin de partie | D-244 à D-252 | f63131b |
| I-08-04 Vie politique et élections | D-253 à D-262 | 932189a |
| I-09-01 Rattrapage d'absence | D-263 à D-268 | 209a833 |
| I-09-02 Stabilisation, simulation longue | D-269 à D-273 | 8538ccd |
| I-09-03 Performances (outil ; mesure sur le PC) | D-274 à D-276 | a68567f |
| I-09-04 Version candidate (menu, documentation) | D-277 à D-279 | 9e6f18f |
| I-09-05 Correction de `test_i0204` (tests seulement) | D-285, D-286 | (ce commit) |

## 3. Ce que le joueur voit changer depuis le lot L4

Résumé ; le détail est dans `docs/GUIDE_VERSION_CANDIDATE.md`.
- Les services servent les immeubles qu'ils atteignent par la route ; les équipements ont du
  personnel, des files d'attente, et chaque habitant a une santé.
- Les ménages ont ou non une voiture, choisissent leur mode ; bouchons par quartier, livraisons.
- Satisfaction en sept dimensions, plaintes, tensions, fêtes de quartier ; climat, épisodes
  extrêmes, pollution qui suit le vent.
- Gestion › Budget et politique : sections, politiques, dossiers de l'administration, opinion par
  groupe, consultations, pétitions, crises, tutelle, élections et promesses de mandat.
- Au chargement, la ville rattrape le temps d'absence (30 jours au plus).
- Six réglages nouveaux (Paramètres › Jeu).

## 4. Conditions de livraison du lot

### Corrections faites pendant la stabilisation (I-09-02)

- **`test_i0111`, sauvegarde automatique non déterministe** (défaut apparu en I-07-02/03,
  bisection sur les copies d'étiquettes) : au chargement, la charge des centrales était lue avant
  d'être recalculée, donc héritée de la partie d'avant ; les baux signés au chargement en
  dépendaient. Seconde passe d'effets au chargement (D-269), accessibilité aux emplois remise à zéro
  (D-270). `test_i0111` : 25/25.
- **Causes de plaintes** jamais reconnues par les revendications politiques (indice contre texte,
  D-271).

### Série finale

Série complète sur le commit de I-09-04 (`9e6f18f`), un test à la fois, 57 tests (journaux
dans `journaux_L5P/serie/`, résumé dans `resume.txt`) : **45 tests entièrement réussis**, 12 avec
au moins un échec. Chaque échec a été rejoué ou contre-vérifié sur l'étiquette `L4` et sur
`avant-I-09-02` (`contre_L4.log`, `contre_0902.log`), puis classé :

- **Tests à remettre à jour (le jeu est juste, le test était resté à l'état d'avant)**, adaptés
  après la série (D-280 à D-284) et rejoués : `test_i0102` 15/15, `test_phase3` 19/19,
  `test_i0302` 12/13 (reste T-ECO-11, ancien), `test_i0502` 12/12 (T-SER-16 sauté : emplacement 3
  réécrit par `test_run`), `test_i0203` 37/41 (voir plus bas).
- **Tirage au hasard (cartes sans graine)**, réussis au second passage : `test_i0706` (0 canicule
  tirée, puis 21/21), `test_i0305` (T-ECO-12 −32 %, puis 4/4).
- **Échecs déjà présents sur L4** : `test_i0204c` D-41 (×2), `test_i0205` D-46 (coût) et §K,
  `test_i0302` T-ECO-11, `test_phase3b` taxis à 0, `test_phase45` accident.
- **`test_i0204` 28/30 — corrigé en I-09-05 (dans le test, pas dans le jeu)** : T-OBL-02 (le
  jeune de 20 ans reste chez ses parents) et le scénario pondéré de 30 jours (un immeuble à 13
  pour 12). La bisection avait désigné I-06-01 ; une seconde mesure a montré que T-OBL-02 échoue
  aussi sur `I-05-05` une fois sur deux. Causes : le jeune, sans emploi, a rarement un logement à
  sa portée (règle prévue) ; la fabrication des ménages pondérés du test réunissait des ménages de
  types de logement différents (D-285, D-286). Après correction : 30/30 trois fois de suite.
- **Coût** : `test_i0204c` D-42 8,54 ms au plus ; `test_audit` fin de journée 164,9 ms (L4 :
  89,6 ms), fin de mois 19,4 ms — la journée porte maintenant les services, la mobilité, le
  climat, l'environnement et la gouvernance ; verdict sur le PC (choix P).
- `test_etat` réussi, `test_i0603` 19 vérifications réussies, `test_run` et `test_compat` jusqu'à
  « TEST FIN ».

Les tests de simulation longue (5 graines × 360 jours, 10 parties × 360 jours) et les mesures de
performance se font sur votre PC (menu, choix N et P).

### Tests existants adaptés pendant le lot

Avec justification et différentiel dans `journaux_L5P/tests_adaptes/` : `test_i0402`,
`invariants.gd`, `test_i0104`, `test_i0205`, `test_i0203`, `test_i0204`, `test_i0202` (I-05-00) ;
`test_i0102` (I-05-03) ; `test_i0301`, `test_menages` (I-05-04) ; `test_i0701` (I-07-02) ;
`test_i0502` (I-07-03) ; `test_i0107` (I-07-04) ; `test_i0503`, `test_i0705` (I-07-06) ;
`forcer.gd`, `test_i0101`, `test_i0305`, `test_phase3b` (I-08-01) ; `test_i0101`, `test_i0302`
(I-08-02) ; `test_i0802` (I-08-03) ; `test_i0803` (I-08-04) ; après la série finale :
`test_i0102`, `test_phase3`, `test_i0302`, `test_i0203`, `test_i0502` (D-280 à D-284,
`L5P-serie_*.diff`).

### Série du choix N sur le PC du propriétaire (19 déc. 2026, 19 h 11)

Journaux dans `journaux_L5P/pc_2026-12-19_1911/`. 28 tests : 20 sans échec, dont
`test_i0502` 13/13, `test_i0111` 25/25, `test_i0102` 15/15, `test_v11_simulation` (16 min) et
`test_v11_endurance` (mémoire stable, 218,7 à 218,9 Mo). Échecs :
- **Réglages du joueur lus par les tests** : `test_i0804` 22/26 (scrutin au jour 27 au lieu de
  18 : réglage « Élections » sur 9 ans) et `test_i0706` 20/21 (« Épisodes climatiques » pas sur
  « Réduits »). Le jeu est juste ; les tests doivent imposer les réglages par défaut (proposé).
- **Seuils de temps dépassés sur le PC** : T-SER-07 (accès par le réseau, médiane 3,7 ms pour
  2), T-SOC-12 (5,2 ms extrapolés pour 4), T-ENV-13 (air et bruit 3,3 ms pour 2) ; `test_audit`
  fin de journée 291,7 ms, fin de mois 38,2 ms. À rapprocher de la mesure P.
- **Déjà connus** : `test_i0302` T-ECO-11, `test_phase3b` taxis à 0.

## 5. Sauvegardes

Le format reste 11 ; les nouvelles données sont des sections facultatives (institutions, aides,
mobilité, logistique, climat, environnement, politiques, gouvernance, politique, satisfaction,
social) et `meta.saved_unix` / `meta.rattrapage_reste`. Une section absente vaut un état vide ou
recréé (opinion : 30 jours de grâce ; tutelle si 6 mois négatifs).

## 6. Décisions prises pendant le lot

Toutes dans `rapports/L5P_DECISIONS.md`, avec leur raison, par intervention (tableau du §2).

## 7. Réserves et points ouverts

**À décider par le propriétaire :**
- **I-03-06** (lot L3) : sauvegarder les postes ouverts des entreprises. Toujours en attente de
  votre accord ; non fait.
- **D-156** : l'aide au logement reste payée par la ville (votre décision D-102 A) alors que
  `05_04` la classe nationale. Contradiction à trancher.
- **D-265** : pas de passes d'agents pendant le rattrapage (les résultats du jour n'en dépendent
  pas). À revoir si vous voulez les 24 passes horaires.
- **Équilibre du jeu** (gardé tel quel, [PI]) : approbation de départ basse (0,37 au jour 40 de la
  ville de référence ; retraités 0,23), votes très tranchés (1 % à 53 %), inondations fréquentes en
  « Normaux » (≈ 187 en 20 ans), délinquance élevée de la ville de test.
- **Priorité des postes publics** : la ville de test offre environ 7 000 postes privés libres ; les
  institutions recrutent dans le même marché (constat de I-07-03).

**Performances (I-09-03) :** verdict sur votre PC (menu, choix P). Candidates d'après la mesure
indicative d'ici : clôture du mois (39,8 ms pour 5), Gestion (onglet Bâtiments 99,9 ms pour 16),
étapes seules longues « ménages » (130 ms le jour de l'accessibilité) et « économie » (90 ms).
Aucune optimisation n'est faite sans votre mesure (D-275).

**Constats :**
- **Jeune sans emploi** : à 950 de revenu, 10 à 32 logements libres sur 350 à 450 sont à sa
  portée dans la ville d'essai ; il reste chez ses parents (I-09-05, équilibre au propriétaire).
- **`test_i0203` adapté, 37/41**, mêmes échecs qu'à `avant-I-09-02` : T-DEM-04 (le poste libéré
  est repris le jour même par d'autres), T-DEM-09 ×2 (natalité 2,3 ‰ pour 7 à 13 ‰ : les
  logements pleins refusent les naissances, D-95), T-DEM-13 (44 ms par jour pour 2 ms). Un premier
  passage a aussi donné deux échecs de réglage des décès et une erreur de script, absents au
  second : tirage au hasard.
- **Tests au hasard** : `test_i0706`, `test_i0305`, `test_i0203` dépendent de cartes sans graine.
- `test_v11_simulation` : le plancher de chômage de 3 % n'est pas atteint dans la ville
  automatique (0 à 2,4 %, trop de postes pour les actifs, D-272) ; même cause que T-ECO-11.
- La ville automatique perd ses commerces en surnombre (≈ 35 % en 90 jours après le jour 60) et
  environ 15 % de sa population sur la même période.
- Bus à vitesse fixe (la congestion ne les ralentit pas) ; plaintes 3 à 4 ms par jour ;
  `test_ui` demande une fenêtre ; T-ENV-13 et T-ENV-14 à mesurer sur le PC.

## 8. Archive

Archive de travail pour les tests sur le PC : `CITE-L5P-tests.zip` (pas l'archive du lot). À la
validation : étiquette `L5P` sur le commit de ce rapport ; archive `CITE-L5P.zip` tirée de
l'étiquette, empreinte SHA-256 notée dans `ETAT_CONTINUITE.md`.
