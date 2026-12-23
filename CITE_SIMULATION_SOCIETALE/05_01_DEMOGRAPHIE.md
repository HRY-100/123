# CITÉ — Phase 5.1 : Démographie et population

Rédigé le 9 décembre 2026. Base : révision 17, phases 1 à 4 validées.
- **D3** : les ménages d'abord ; totaux calculés ; ménages pondérés au-delà de 10 000 agents.
- **Architecture §7.3** : `demography.gd`.
- **P4-D1 à P4-D4.**

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante.
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Personne | Tableaux indexés de `citizens.gd` (`_home`, `_age`, `_job`, `_hh`, `_work`…, l. 65-80) | Indice instable : retrait par échange avec le dernier (`_remove_agent`, `citizens.gd:454`) |
| Âge | `_age` : 0 enfant, 1 actif, 2 senior (`citizens.gd:66`) | 3 classes figées à la création ; personne ne vieillit |
| Ménage | `households.gd` : `home`, `prof`, `size`, `mem` (6 membres au plus), `income`, `rent` (l. 40-46) | Composition tirée à l'arrivée (`pick_comp`, l. 81), figée ensuite |
| Profils | 6 profils avec part, compositions et salaire (`households.gd:17-24`) | Catégorie sociale par ménage, immuable |
| Population | `_residents`, flux agrégé : `inflow` et `outflow` (`city_life.gd:343-345`) ; `_pop = int(_residents)` (`city_life.gd:61-62`) | Les agents **suivent** ce chiffre (`citizens._process_inner`, `citizens.gd:552`) : la population n'est pas la somme des ménages |
| Arrivées | `_add_household` (`citizens.gd:230`) : profil, composition, logement abordable (`_find_home`, l. 269) | Déclenchées par l'écart `count < _residents`, pas par une décision de ménage |
| Départs | `consider_move` → 2 (`citizens.gd:347`) ; retrait aléatoire quand `count > _residents` (`citizens.gd:565-573`) ; `outflow` agrégé | Trois mécanismes ; `citizens.gd:359` et `city_build.gd:814` écrivent `_residents` |
| Au-delà de 10 000 | Groupes anonymes : `grp_total = _residents − count` (`citizens.gd:575`), répartis par `_recompute_groups` (l. 527) | Ni ménages, ni âges, ni identités |
| Naissances, décès, vieillissement, couples, séparations | — | Absents (DEM-03 à 09) |
| Sauvegarde | `citizens.save_data` (`citizens.gd:1080`) : agents (`home`, `age`, `job`, `start`, `hh`, `work`), ménages (`hh_home`, `hh_prof`) par rang de bâtiment | Pas d'identifiants ; `income` et `rent` recalculés |
| Tests | test_menages (20 / 20), test_phase2 (18 / 18) | Couvrent arrivées, déménagements, rechargement ; rien sur le cycle de vie |

---

## B. Objectifs fonctionnels

1. **Population = somme des ménages**, à tout instant et après rechargement (D3). `_residents`, `_pop` et les groupes anonymes disparaissent comme sources.
2. **Chaque personne** a :
   - un identifiant stable ;
   - une date de naissance ;
   - un ménage ;
   - un statut d'activité : enfant, élève, étudiant, actif occupé, chômeur, inactif, retraité.
3. **Cycle de vie** : naissance, entrée à l'école, majorité, départ du foyer, mise en couple, séparation, retraite, décès. Les transitions se font aux pas quotidiens et mensuels, jamais à chaque image.
4. **Migrations par décision de ménage.** Un arrivant est un ménage qui trouve un logement. Un départ est un ménage qui décide de partir.
5. **Au-delà de 10 000 agents, des ménages pondérés** gardent âges, compositions et logements.
6. **Agrégats exacts** : pyramide des âges, natalité, mortalité, solde migratoire, taille des ménages, actifs et inactifs, par quartier.
7. **Les besoins selon l'âge** (crèche, école, santé, emploi, retraites) sont publiés pour les dimensions 5.2 à 5.4.

---

## C. Règles de simulation

### C.1 Échelle du temps démographique [DÉC P5.1-D1]

Une journée de jeu dure 120 s (`DAY_LENGTH`) et un mois 30 jours (`DAYS_PER_MONTH`), soit 1 h réelle à ×1.

- **Proposition du propriétaire : 6 minutes = 1 an**, c'est-à-dire **une année démographique = 3 jours de jeu** (`DEMO_YEAR_DAYS = 3` [PI]).
  - Elle est comptée en **temps simulé** (6 min à ×1, 45 s à ×8), conformément à P4-D1 : les résultats ne dépendent pas de la vitesse.
- **Durées obtenues :**

| Durée de vie réelle | Jours de jeu | À ×1 | À ×8 |
|---|---|---|---|
| 1 an | 3 | 6 min | 45 s |
| Enfance (0–17 ans) | 54 | 1 h 48 | 13,5 min |
| Vie active (18–63 ans) | 138 | 4 h 36 | 34,5 min |
| Vie entière (≈ 83 ans) | 249 | 8 h 18 | 1 h 02 |
| 1 mois de budget | 30 jours = **10 ans** | 1 h | 7,5 min |

- **Conséquences assumées :**
  - **Le budget mensuel couvre 10 années de vie.** Les revenus des ménages sont déjà recalculés chaque jour (`households.compute`, `citizens.on_day`, `citizens.gd:514`), donc pas de rupture. Mais les indicateurs démographiques sont publiés **par année démographique** (3 jours), pas par mois.
  - **Toutes les durées des règles de population sont exprimées en années démographiques**, jamais en mois de jeu. Exemple : chômage de longue durée = 1 an = 3 jours.
  - **Renouvellement rapide.** Pour 10 000 habitants, environ 30 naissances et 30 décès par jour de jeu (≈ 10 ‰ ÷ 3 jours). La ville change de génération en une session de 8 h à ×1.

### C.2 Âges et statuts### C.2 Âges et statuts

| Âge (années) | Statut par défaut | Effets |
|---|---|---|
| 0–2 | Petite enfance | Besoin de crèche (5.4) |
| 3–17 | Élève | Place d'école (`_work` = école, comme aujourd'hui) |
| 18–24 | Étudiant (part `STUDENT_SHARE` = 0,45 [PI]) ou actif | Étudiant : pas d'emploi ; revenu faible ou aide |
| 18–63 | Actif : occupé ou chômeur ; inactif (part `INACTIVE_SHARE` = 0,08 [PI]) | Marché du travail (5.2) |
| ≥ `RETIRE_AGE` = 64 [PI] | Retraité | Pension (`PENSION`, `households.gd:25`) ; libère son poste |

- `RETIRE_AGE = 64` reprend l'âge légal visé par la réforme française de 2023. C'est une valeur de départ, réglable.
- **Compatibilité.** L'actuel `_age` (0, 1, 2) est conservé comme **valeur dérivée**, recalculée à chaque passage d'âge : 0 si < 18, 1 si actif ou étudiant, 2 si retraité. Les nombreux lecteurs actuels (emplois, trajets, revenus) ne changent pas.

### C.3 Naissances [DÉC P5.1-D3]

- **Couples pouvant avoir un enfant** :
  - **femme-homme** : facteur `F_COUPLE_FH` = 1 ;
  - **femme-femme** : facteur `F_COUPLE_FF` = 0,35 [PI] (procréation médicalement assistée : démarche plus longue) ;
  - **homme-homme** : **aucune procréation** ;
  - **mère seule** : facteur 0,10 [PI] ;
  - **père seul** : aucune.
- **Conditions d'éligibilité** :
  - au moins une femme de 18 à 44 ans dans le couple : c'est son âge qui compte, ou celui de la plus jeune pour un couple femme-femme ;
  - moins de 3 enfants ;
  - de la place dans le logement (§C.8).
- **Probabilité annuelle**, tirée une fois par année démographique : `p = BIRTH_BASE × f_couple × f_âge × f_enfants × f_place × f_revenu`
  - `BIRTH_BASE` = 0,14 [PI]
  - `f_âge` = 1 de 25 à 37 ans, 0,6 de 18 à 24 ans et de 38 à 41 ans, 0,2 de 42 à 44 ans [PI]
  - `f_enfants` = 1 ; 0,8 ; 0,35 pour 0, 1 et 2 enfants [PI]
  - `f_place` = 0 si le logement est plein, 1 sinon
  - `f_revenu` = 0,85 si le taux d'effort dépasse `EFFORT_HIGH` (`households.gd:36`), 1 sinon [PI]
- **Sexe du nouveau-né :** fille avec la probabilité 0,488 [PI], soit environ 105 garçons pour 100 filles. C'est l'ordre de grandeur habituel, à vérifier.
- **Cible d'équilibrage :** natalité brute de **9 à 11 naissances pour 1 000 habitants par an**, pour une population d'âge comparable à la France.
  - Ordre de grandeur calculé à partir de l'Insee : 645 000 naissances en 2025, rapportées à environ 68 millions d'habitants, soit environ 9,5 ‰.
  - Le chiffre de population est une approximation, à vérifier.

### C.4 Décès [DÉC P5.1-D2]

- **Mortalité naturelle selon l'âge**, loi de Gompertz : `q(a) = min(0,5 ; A × exp(B × a))` par an, plus la mortalité infantile `q(0) = 0,004`.
  - L'Insee indique 4 décès pour 1 000 naissances en 2025.
  - Valeurs de départ [PI] : `B = 0,09` ; `A = 3,6·10⁻⁵` pour les hommes et `2,2·10⁻⁵` pour les femmes. Calcul de contrôle fait pour ce document (table annuelle de 0 à 120 ans, hors modulateurs et hors incidents) : e₀ = 80,5 ans pour les hommes et 85,9 ans pour les femmes.
- **Cibles :** espérance de vie à la naissance de **80 à 86 ans**, et mortalité brute de 9 à 11 ‰ à structure d'âge comparable.
  - L'Insee donne, pour 2025, 80,3 ans pour les hommes et 85,9 ans pour les femmes.
  - Un test vérifie l'espérance de vie calculée à partir de la table `q(a)` (§N).
- **Modulateurs** pour les dimensions suivantes : santé (5.7, pollution, accès aux soins) et précarité (5.6). Ce sont des multiplicateurs bornés entre 0,7 et 1,5 [PI], neutres (1) tant que ces dimensions ne sont pas faites.
- **Décision antérieure levée par le propriétaire (P5.1-D2) :** des décès peuvent désormais résulter d'incidents mal secourus (§C.4 bis).
- Le sexe module la mortalité naturelle par le paramètre `A` ci-dessus.

### C.4 bis Décès liés aux incidents [DÉC P5.1-D2]

**Principe de jouabilité.**
- Un décès n'arrive **que si le secours est en retard**. Il est toujours **rare**, **plafonné**, **expliqué** (journal, cause, délai) et **réglable**.
- Un joueur qui couvre la ville en stations et paie ses budgets ne doit presque jamais en voir.

| Cause | Incident (existant ou nouveau) | Délai sans risque | Délai de risque maximal | Probabilité maximale par victime exposée [PI] | Victimes exposées | Plafond par incident |
|---|---|---|---|---|---|---|
| **Incendie** (pompiers en retard) | Incendie (`dispatch`, `TYPE_NAMES[0]`) | `FIRE_SAVE` = 40 s (`dispatch.gd:21`) | `FIRE_LOST` = 80 s (`dispatch.gd:22`) | 0,04 | Occupants présents dans le bâtiment (agents à la maison, au travail ou à l'école ; ménages pondérés en espérance) | 3 |
| **Maladie** (ambulance en retard) | Malaise (`TYPE_NAMES[1]`) | `MED_HOSP` = 60 s (`dispatch.gd:24`) | `MED_GIVE` = 120 s (`dispatch.gd:25`) | 0,20 (0,30 au-delà de 75 ans) | La personne en malaise | 1 |
| **Criminalité** (police en retard) | **Agression** (nouveau, variante violente du cambriolage, part 5 % des cambriolages [PI], conçu en 5.4 / 5.6) | `THEFT_CATCH` = 30 s (`dispatch.gd:26`) | `THEFT_GIVE` = 60 s (`dispatch.gd:27`) | 0,08 | La victime | 1 |
| **Précarité** (secours en retard) | **Détresse à la rue** (nouveau : personne sans abri, plus fréquente en hiver et la nuit, conçu en 5.4 / 5.6 ; secouru par une ambulance) | 60 s | 120 s | 0,12 | La personne sans abri | 1 |

- **Probabilité** pour un délai `d` : `p = P_MAX × clamp((d − d_ok) ÷ (d_max − d_ok), 0, 1)`. Sans aucune station du bon type, `d` = ∞, donc `p = P_MAX`.
- **Garde-fous de jouabilité** [PI] :
  1. **Plafond quotidien** : au plus `0,3 ‰` de la population par jour de jeu en décès liés aux incidents, avec au minimum 1 autorisé par jour. Les décès au-delà deviennent des **blessés graves**, sans décès.
  2. **Période de grâce** : aucun décès lié aux incidents tant que la ville a moins de 500 habitants, ou pendant les 10 premières années démographiques (30 jours) d'une partie.
  3. **Blessé grave d'abord** : une personne non décédée mais exposée devient « blessée ». Elle est indisponible pour le travail ou l'école pendant 1 an démographique et son ménage voit sa satisfaction baisser. Le dommage reste visible sans tuer.
  4. **Réglage de difficulté** dans les paramètres (nouveau) : **Désactivés** (0) ; **Réduits** (× 0,5, valeur par défaut proposée) ; **Réalistes** (× 1).
  5. **Explication** : chaque décès publie `deces` avec `cause` = l'incident, son délai, et le service manquant ; le journal le dit en clair (« Incendie (12, 30) : pompiers arrivés en 95 s, 1 victime »).
- **Ordre de grandeur visé :** dans une ville bien desservie, moins de 2 % des décès sont liés aux incidents ; dans une ville sans services, au plus 15 à 20 % (tests T-DEM-15 et T-DEM-16).
- Les conséquences sur le moral, l'attractivité et la réputation des services relèvent de 5.4 et 5.6 ; ici, seul le décès et ses effets démographiques sont définis.

### C.5 Vieillissement et passages

- L'âge est **calculé** à partir de la date de naissance : `âge = (jour − naissance) / DEMO_YEAR_DAYS`.
- Un **passage** est détecté au traitement mensuel des personnes, réparti sur les jours (§F.1) : 3 ans, 18 ans, 25 ans (fin de la période étudiante possible), `RETIRE_AGE`.
- Chaque passage met à jour le statut et `_age`, puis publie `passage_age` avec l'ancien et le nouveau statut.

### C.6 Ménages : formation, départ des enfants, séparation, recomposition

| Transition | Condition | Probabilité annuelle [PI] | Résultat |
|---|---|---|---|
| **Départ du foyer** | Adulte de 18 à 30 ans vivant chez ses parents | 0,15 à 18 ans, montant jusqu'à 0,35 à 25 ans | Nouveau ménage d'une personne s'il trouve un logement abordable (`_find_home`, `citizens.gd:269`) ; sinon il reste (réessai l'an suivant) ; après 2 échecs, départ de la ville avec la probabilité 0,3 |
| **Mise en couple** | Adulte seul de 20 à 50 ans | 0,10 | Type de couple tiré : femme-homme, ou de même sexe avec la probabilité `SAME_SEX_SHARE` = 0,03 [PI, à vérifier] ; partenaire du sexe voulu tiré parmi les adultes seuls de la ville, d'âge proche (± 8 ans) ; sinon un partenaire arrive de l'extérieur (`arrivee` d'une personne) avec la probabilité 0,4 ; les deux ménages fusionnent dans le logement le plus grand, s'il a la place, ou cherchent un logement |
| **Séparation** | Couple | 0,02 | Un adulte part et forme un ménage ; les enfants restent avec l'autre (le ménage devient monoparental) ; recherche de logement, sinon départ de la ville |
| **Décès d'un membre** | — | §C.4 | Membre retiré ; ménage vidé : logement libéré ; mineurs sans adulte : ils quittent la ville (placés dans leur famille hors de la ville), avec un événement |
| **Recomposition** | Adulte seul avec enfants | même règle que la mise en couple | Fusion des ménages |

- Le **profil social** du ménage (`households.PROFILES`) est recalculé après chaque transition, selon des règles simples :
  - retraité si tous les adultes sont retraités ;
  - étudiant si tous les adultes sont étudiants ;
  - monoparental si 1 adulte avec enfants.
  - Sinon, il garde son niveau : modeste, intermédiaire ou aisé. La mobilité sociale relève de la dimension 5.6.

### C.7 Migrations

- **Arrivées.** Chaque jour, une **demande d'arrivée** en ménages :
  - `arrivées/jour = clamp(logements_libres × ATTRACT_RATE × attractivité, 0, ARRIVALS_MAX)`
  - `ATTRACT_RATE` = 0,04 [PI] ; `ARRIVALS_MAX` = 40 ménages par jour [PI].
  - **Attractivité** : la formule actuelle (`city_life.gd:340`) est reprise, puis décomposée par quartier en 5.3 et 5.6 (emploi, logement, coût de la vie, services, environnement, sécurité, selon le cahier des charges §2).
  - Chaque arrivant est un ménage tiré par `pick_profile` et `pick_comp` (`households.gd:72, 81`), avec des âges tirés dans des tranches réalistes. Il **n'entre que s'il trouve un logement abordable**, comme aujourd'hui (`_add_household`, `citizens.gd:230`).
- **Départs.** Uniquement par décision de ménage :
  - taux d'effort excessif (règle existante, `consider_move`, `citizens.gd:347`) ;
  - chômage de longue durée de tous les actifs, au-delà d'1 an démographique (3 jours) [PI] : probabilité 0,25 par an [PI] ;
  - satisfaction du logement inférieure à 0,25 : probabilité 0,15 par an [PI] ;
  - échecs répétés de décohabitation ou de séparation (§C.6).
- **Supprimés :** le flux `outflow` agrégé (`city_life.gd:344`) et le retrait aléatoire de ménages (`citizens.gd:565-573`).

### C.8 Capacité des logements

- La capacité actuelle est en personnes : `floors × w × d × 6` (`_capacity`, `citizens.gd:225`). Elle reste la règle tant que la dimension 5.3 (logements distincts, LOG-01) n'est pas faite.
- **Personne en trop :** une naissance est refusée (`f_place` = 0). Une mise en couple ou une recomposition qui dépasse la capacité déclenche une recherche de logement.
- **Pas de surpeuplement forcé en 5.1** ; le surpeuplement sera un état du logement en 5.3.

---

## D. Données nécessaires

| Donnée | Niveau | Type | Nouveau ? |
|---|---|---|---|
| `pid` | personne | int32, identifiant stable (`registry`) | oui |
| `birth` | personne | int32, jour de jeu de naissance, négatif pour les personnes arrivées déjà âgées | oui |
| `sex` | personne | uint8 : 0 femme, 1 homme | oui |
| `status` | personne | uint8 : 0 petite enfance, 1 élève, 2 étudiant, 3 occupé, 4 chômeur, 5 inactif, 6 retraité | oui (remplace et étend `_age` + `_job`) |
| `unemp_since` | personne | int32, jour d'entrée au chômage (−1) | oui |
| `leave_fail` | personne | uint8, échecs de départ du foyer | oui |
| `hurt_until` | personne | int32, jour de fin de blessure grave (−1) | oui |
| `hid` | ménage | int32, identifiant stable | oui |
| `weight` | ménage | uint16 ≥ 1, ménages réels représentés | oui (D3) |
| `formed` | ménage | int32, jour de formation | oui |
| `home`, `prof`, `size`, `mem`, `income`, `rent` | ménage | inchangés (`households.gd:40-46`) | non |
| Compteurs du mois | ville et quartier | naissances, décès, arrivées, départs, formations, séparations | oui |

---

## E. Structures et identifiants

### E.1 Deux niveaux : personnes et agents

- **Personnes** (nouveau, dans `citizens.gd`) :
  - tableaux compacts de **toutes** les personnes représentées : `pid`, `birth`, `sex`, `status`, `hh`, `work`, `unemp_since`, `leave_fail` ;
  - retrait par échange, comme aujourd'hui, avec une table `pid → indice` tenue à jour.
- **Agents** = personnes **visibles et mobiles**, 10 000 au plus (`INDIV_MAX`, `citizens.gd:28`).
  - Les tableaux de déplacement actuels (`_mode`, `_state`, `_timer`, `_start`, `_dest`, `_park`, `_pw`) restent liés aux agents.
  - Une colonne `agent_of_person` (nouveau) fait le lien.
  - Seules les personnes des ménages de poids 1 peuvent avoir un agent.

| Volume estimé | Personnes | Mémoire (≈ 24 octets / personne) |
|---|---|---|
| 10 000 hab. | 10 000 | 0,24 Mo |
| 100 000 hab. | ≈ 25 000 enregistrements, avec les poids | 0,6 Mo |

### E.2 Ménages pondérés (D3)

- Un ménage de poids `w` représente `w` ménages réels **identiques** : même logement, profil, composition et âges. Population = Σ `size × weight`.
- **Création** : quand le plafond d'agents est atteint, les nouveaux ménages restent sans agents (poids 1).
- **Fusion** : tous les 3 jours, les ménages sans agents de même logement, profil et **signature** sont fusionnés en additionnant leurs poids. La signature est le nombre de membres par tranche d'âge de 5 ans et par statut.
- **Plafond d'enregistrements** `HH_RECORDS_MAX` = 20 000 [PI].
- **Réalisation des événements dans un ménage pondéré** : un événement de probabilité `p` touche `k ~ Binomiale(w, p)` copies. Ces `k` copies sont **détachées** en un nouveau ménage de poids `k` sur lequel l'événement s'applique ; le ménage d'origine garde le poids `w − k`.
  - Le tirage binomial est approché par une loi de Poisson pour `w > 50`.
  - Ainsi, les agrégats restent exacts en espérance et la fusion limite le nombre d'enregistrements.

### E.3 Identifiants

- `pid` et `hid` sont attribués par `registry.new_id` (architecture §7.1), jamais réutilisés.
- Les relations sont stockées par identifiant dans la sauvegarde : personne → ménage, ménage → bâtiment (identifiant stable du bâtiment).

---

## F. Algorithmes et calculs

### F.1 Cadences (horloge, architecture §6)

| Traitement | Cadence | Répartition |
|---|---|---|
| Âges, passages, décès, naissances | Annuelle démographique (3 jours) | **Lissée** : chaque jour, 1/3 des ménages, en tranches fixes par indice ; chaque ménage est vu une fois par année démographique |
| Départs du foyer, couples, séparations | Annuelle démographique, même lissage | Idem |
| Arrivées | Quotidienne | 40 ménages par jour au plus [PI] |
| Départs pour chômage ou insatisfaction | Annuelle démographique, lissée | Idem |
| Décès liés aux incidents | À la clôture de chaque incident (`dispatch`) | Plafond quotidien (§C.4 bis) |
| Fusion des ménages pondérés | Tous les 3 jours | Un seul passage, en fin de journée |
| Agrégats | Quotidienne (affichage) ; par année démographique (historique) | — |

Priorité dans l'ordre quotidien : 40, après `citizens.on_day` (architecture §6.2).

### F.2 Traitement d'un ménage (une fois par année démographique)

```
pour chaque personne du ménage :
    a ← âge(jour, birth)
    si tirage < q(a) × modulateurs : décès → C.4, C.6
    sinon si a franchit un seuil : passage → C.5
si ménage éligible (C.3) et tirage < p_naissance : naissance
pour chaque adulte de 18 à 30 ans chez ses parents : départ du foyer ? (C.6)
si adulte seul : mise en couple ? ; si couple : séparation ? (C.6)
si ménage pondéré : chaque tirage devient « k copies » (E.2)
mettre à jour profil, taille, revenu du ménage (households.compute au jour suivant)
publier les événements (J)
```

### F.3 Agrégats (exacts, pondérés)

- Population = Σ ménages `size × weight`.
- Pyramide par tranches de 5 ans.
- Natalité et mortalité en ‰ : naissances ou décès de l'année démographique ÷ population moyenne × 1 000.
- Solde migratoire = arrivées − départs, en personnes.
- Taille moyenne des ménages = population ÷ Σ poids.
- Rapport de dépendance = (moins de 18 ans + retraités) ÷ actifs, au sens de 18 à 63 ans non retraités.
- Tout est calculé aussi par quartier (64 quartiers, `Q_SIZE`, `city_data.gd:529`).

### F.4 Coût estimé

Le traitement annuel est lissé sur 3 jours :
- 10 000 personnes : ≈ 3 300 personnes par jour ;
- 25 000 enregistrements : ≈ 8 300 personnes par jour.

C'est 10 fois plus fréquent qu'avec 1 an = 1 mois. Chaque traitement fait quelques tirages et comparaisons.
- **Cible :** ≤ 2 ms par jour à 10 000 personnes, à mesurer en phase 7.
- **Si elle est dépassée :** le traitement du jour est découpé en 4 tranches sur les heures simulées (cadence `hour`).
- Comparaison : `_end_of_day` mesure aujourd'hui 12,5 ms (test_audit).

---

## G. Fonctions existantes à modifier

| Fonction | Fichier:ligne | Modification |
|---|---|---|
| `_advance_city` | `city_life.gd:319` | Retirer `inflow`, `outflow` et l'écriture de `_residents` (l. 343-345) ; garder l'attractivité (l. 340), exposée à `demography` |
| `_compute_stats` | `city_life.gd:8` | `_pop` = Σ ménages pondérés ; plus de plafonnement par `_residents` (l. 58-62) |
| `_evict` | `city_build.gd:810` | Ne plus écrire `_residents` ni `_homeless` (l. 814-815) : l'expulsion relève de `citizens` (relogement) |
| `_add_household` | `citizens.gd:230` | Appelée par la demande d'arrivée (§C.7), non par l'écart avec `_residents` ; tire des dates de naissance ; attribue `hid` et `pid` ; sans agent au-delà du plafond |
| `_add_agent` | `citizens.gd:365` | Prend une personne existante (`pid`) ; `age` dérivé du statut |
| `_remove_agent`, `_remove_household` | `citizens.gd:454, 442` | Séparer « retirer l'agent » de « retirer la personne » |
| `consider_move` | `citizens.gd:347` | Ne plus écrire `_residents` (l. 359) ; ajouter les motifs de départ de §C.7 |
| `_process_inner` | `citizens.gd:552` | Retirer le pilotage par `_residents` (l. 557-573) et les groupes (l. 575-580) ; l'emploi des personnes sans agent passe par les ménages pondérés (détail en 5.2) |
| `_recompute_groups` | `citizens.gd:527` | Supprimée en fin de transition (remplacée par E.2) |
| `on_day` | `citizens.gd:514` | Inchangée dans son rôle ; `demography.on_day` vient juste après (horloge) |
| `households.add` / `remove` | `households.gd:86, 143` | Colonnes `hid`, `weight`, `formed` ; table `hid → indice` |
| `households.compute` | `households.gd:183` | Revenus selon `status` (étudiant, inactif, retraité) et `weight` |
| `households.estimate_income` | `households.gd:167` | Inchangée (estimation à l'arrivée) |
| `save_data` / `load_data` | `citizens.gd:1080, 1105` | Version 11 (§L) |

---

## H. Nouveaux fichiers

- **`bench/demography.gd`** (prévu par l'architecture, §7.3). Il contient :
  - les paramètres (§C), en constantes regroupées en tête ;
  - `on_day()` (tranche du jour) ;
  - `on_month()` (fusion, historique) ;
  - `process_household(h)` (§F.2) ;
  - les tables `q(a)` ;
  - les agrégats démographiques par quartier.
- Il agit **uniquement par les fonctions de `citizens` et `households`** : il n'écrit jamais leurs tableaux directement.
- Aucun autre fichier nouveau.

---

## I. Interactions avec les autres systèmes

| Système | Sens | Échange |
|---|---|---|
| Emploi (5.2) | → | Passage à 18 ans, à 25 ans et à la retraite : entrée ou sortie de la population active ; décès d'un actif : poste libéré (`_unassign`, `citizens.gd:844`) |
| Emploi (5.2) | ← | Chômage de longue durée : motif de départ (§C.7) |
| Logement (5.3) | ↔ | Naissances limitées par la place ; décohabitation, couple et séparation demandent un logement ; logement libéré au décès ou au départ |
| Services (5.4) | → | Besoins par âge et par quartier : crèche (0–2), école (3–17), soins (seniors) |
| Services (5.4) | ← | Aides (`AID_CHILD`, `PENSION`, `households.gd:25-28`) selon les statuts |
| Mobilité (5.5) | → | Agents créés et retirés avec les personnes ; élèves et actifs ont un trajet |
| Vie sociale (5.6) | ↔ | Séparation et précarité ; cohésion de quartier selon l'ancienneté (`formed`) |
| Environnement et santé (5.7) | ← | Modulateur de mortalité |
| Gouvernance (5.8) | → | Électeurs = adultes ; pyramide des âges pour les politiques |
| Grand livre | → | Pensions et aides versées selon les statuts (architecture §7.2) |

---

## J. Événements déclencheurs

Tous les événements sont publiés au format de l'architecture §5.2 : `kind`, `day`, `src = "demography"` ou `"citizens"`, `ids`, `vals`, `cause`.

| Événement (cahier des charges) | `kind` (nouveau sauf mention) | `ids` | `vals` |
|---|---|---|---|
| CitizenBorn | `naissance` | `pid`, `hid`, `bld` | `weight` |
| CitizenAged | `passage_age` | `pid`, `hid` | `from`, `to` (statuts) |
| HouseholdFormed | `menage_forme` | `hid`, `bld`, parent `hid` | motif : décohabitation, couple, séparation |
| HouseholdSplit | `menage_separe` | `hid` d'origine, nouveau `hid` | `weight` |
| CitizenMoved | `demenagement` (existant, `events.gd:29`) | `hid`, `from_bld`, `to_bld` | quartiers d'origine et d'arrivée |
| CitizenDied | `deces` | `pid`, `hid`, `bld` | `age` |
| Arrivée, départ | `arrivee`, `depart` (existants, `events.gd:27-28`) | `hid`, `bld` | personnes, motif |

Les compteurs `week`, `month` et `total` d'`events.gd` (l. 50-52) servent aux résumés et à l'interface.

---

## K. Conséquences immédiates et différées

| Déclencheur | Immédiat | Différé |
|---|---|---|
| Naissance | +1 habitant ; la taille du ménage augmente ; aide enfant si éligible | 3 ans (9 jours) plus tard, demande d'école ; 18 ans (54 jours) plus tard, demande d'emploi et de logement |
| Décès lié à un incident | Comme un décès ; journal avec cause et délai | Baisse de satisfaction du ménage et du quartier ; effets sur le moral et l'attractivité (5.4, 5.6) |
| Blessé grave | Indisponible 1 an (3 jours) pour le travail ou l'école | Revenu du ménage réduit si l'absence dure |
| Décès | −1 habitant ; revenu du ménage modifié ; poste ou place d'école libéré | Logement libéré si ménage vide ; profil recalculé (couple → seul) ; possible départ ou déménagement |
| Passage à 18 ans | Statut étudiant ou actif ; recherche d'emploi | Départ du foyer, nouveau ménage, demande de logement |
| Retraite | Poste libéré ; pension | Hausse de la demande de soins ; baisse de revenu, possible déménagement |
| Couple | Fusion des ménages ; logement libéré ou recherche | Hausse de la probabilité de naissance |
| Séparation | Nouveau ménage ; demande de logement | Ménage monoparental : revenu plus faible, précarité possible (5.6) |
| Arrivées soutenues | Logements occupés, demande d'emploi | Vieillissement ou rajeunissement selon les profils arrivants |

**Garde-fous contre les emballements** [PI] :
- arrivées plafonnées par jour ;
- naissances bornées par la place ;
- mortalité bornée (`q ≤ 0,5`) ;
- départs pour chômage plafonnés à 2 % des ménages par année démographique ;
- décès liés aux incidents plafonnés par jour, avec période de grâce et réglage de difficulté (§C.4 bis).

---

## L. Sauvegardes et migrations

- **Version 11** (architecture §8), section `people` :
  - personnes : `pid`, `birth`, `sex`, `status`, `hurt_until`, `hh` (`hid`), `work` (identifiant stable du bâtiment), `unemp_since`, `leave_fail` ;
  - ménages : `hid`, `weight`, `home`, `prof`, `formed` ;
  - compteurs du registre ;
  - historique démographique (40 dernières années démographiques) ;
  - réglage de difficulté des décès liés aux incidents (dans les paramètres du joueur, pas dans la ville).
- **Ce qui n'est pas sauvegardé, car recalculé :** `income`, `rent`, `_age`, les agrégats du jour, les états de déplacement des agents (déjà le cas pour une partie, `citizens.save_data`, `citizens.gd:1080`).
- **Migration v10 → v11** (`_migrate_v10_to_v11`, nouveau) :
  1. attribuer `pid` et `hid` dans l'ordre des tableaux ;
  2. `birth` : avec `DEMO_YEAR_DAYS` = 3, tirer un âge dans la tranche de l'ancien `_age` (0 → 0 à 17 ; 1 → 18 à 63 ; 2 → 64 à 90), selon une pyramide de référence et une graine fixe ; la migration est donc reproductible ;
  3. `status` d'après `_age` et `_job` ; `sex` tiré (0,5) ; couples des anciens ménages de 2 adultes tirés femme-homme ou de même sexe selon `SAME_SEX_SHARE` ;
  4. **groupes** : `max(0, residents − n)` habitants de l'ancienne sauvegarde deviennent des ménages pondérés, avec la composition moyenne des ménages existants, répartis comme `_recompute_groups` (`citizens.gd:527`) au prorata de la place libre, puis fusionnés ;
  5. contrôle : population migrée = `residents` de l'ancienne sauvegarde, à ± 1 ménage près.
- **Versions 6 à 9** : les migrations existantes sont appliquées d'abord, puis v10 → v11. **Versions 1 à 5**, sans ménages : la population est reconstruite comme en version 5 (`citizens.load_data` renvoie déjà `false` dans ce cas, `citizens.gd:1105`), puis v11.

---

## M. Interfaces et indicateurs

| Indicateur | Formule (§F.3) | Où |
|---|---|---|
| Population totale et par quartier | Σ `size × weight` | Barre du haut (existant), Gestion |
| Pyramide des âges | Tranches de 5 ans | Gestion, onglet Population (nouveau panneau) |
| Natalité, mortalité (‰) | §F.3, par année démographique | Gestion |
| Décès liés aux incidents, par cause et par quartier | Comptes de `deces` avec `cause` | Gestion, onglets Population et Secours |
| Solde naturel, solde migratoire | Naissances − décès ; arrivées − départs | Gestion, résumé hebdomadaire (`events.weekly_summary`, `events.gd:145`) |
| Taille moyenne des ménages | §F.3 | Gestion |
| Actifs, inactifs, étudiants, retraités | Comptes par statut | Gestion (existant par profil, `households.by_prof_people`) |
| Rapport de dépendance | §F.3 | Gestion |
| Espérance de vie simulée | Calculée sur la table `q(a)` × modulateurs | Gestion |
| Fiche d'un bâtiment résidentiel | Ménages, âges, statuts | Fiche (existante, enrichie) |
| Vue thématique « âge moyen » par quartier | moyenne pondérée | Vues (existant, `_view`) |

Toutes ces valeurs sont **calculées** (architecture §9). Aucune n'est stockée comme source.

---

## N. Tests et critères d'acceptation

Ce sont des tests **proposés** : aucun n'est exécuté dans cette phase. Le fichier prévu est `outils/tests/test_demographie.gd` (nouveau, phase 8). Les critères du cahier des charges §2 sont repris en gras.

| ID | Test | Critère vérifiable |
|---|---|---|
| T-DEM-01 | **Naissance** | L'enfant a un `pid` nouveau, appartient au ménage, `size` + 1, population + 1, événement `naissance` publié |
| T-DEM-02 | **Entrée à l'école** | À 3 ans, `status` = élève et une école est attribuée si une place existe (`_work` ≥ 0), sinon il est compté « sans place » |
| T-DEM-03 | **Éligibilité au travail** | À 18 ans, `status` ∈ {étudiant, chômeur, occupé} et `_age` = 1 |
| T-DEM-04 | **Décès** | Personne retirée ; `size` − 1 ; poste libéré ; si le ménage est vide, le logement est libéré ; statistiques du mois + 1 décès |
| T-DEM-05 | **Déménagement** | Les quartiers d'origine et d'arrivée voient leurs comptes changer du même nombre |
| T-DEM-06 | **Sauvegarde** | Après rechargement : mêmes `pid`, `hid`, naissances, statuts, liens personne → ménage → bâtiment |
| T-DEM-07 | Source unique | À chaque jour simulé (100 jours), population affichée = Σ `size × weight` ; aucune écriture de `_residents` (contrôle statique) |
| T-DEM-08 | Espérance de vie de la table | e₀ calculé sur `q(a)` dans [80 ; 86] |
| T-DEM-09 | Taux bruts | Sur une ville de 5 000 habitants à pyramide de référence, pendant 24 années démographiques (72 jours) : natalité et mortalité dans [7 ; 13] ‰ |
| T-DEM-10 | Ménages pondérés | Avec `indiv_max` abaissé à 500 (comme test_menages) : population exacte, enregistrements ≤ `HH_RECORDS_MAX`, agrégats identiques à ± 2 % à ceux d'une ville sans pondération |
| T-DEM-11 | Logement plein | Aucune naissance dans un logement plein ; une mise en couple qui déborde déclenche une recherche de logement |
| T-DEM-12 | Migration v10 → v11 | La sauvegarde de l'emplacement 3 (test_compat) se charge ; population migrée = `residents` ± 1 ménage ; âges dans les tranches |
| T-DEM-13 | Performance | Traitement démographique quotidien ≤ 2 ms à 10 000 personnes, ≤ 4 ms à 25 000 enregistrements (machine de test, puis PC du propriétaire) |
| T-DEM-15 | Décès liés aux incidents, ville bien desservie | Couverture complète en stations, budgets 100 %, 60 années démographiques : décès liés aux incidents < 2 % des décès |
| T-DEM-16 | Décès liés aux incidents, sans services | Aucune station, réglage « Réalistes » : décès liés aux incidents ≤ 20 % des décès ; plafond quotidien jamais dépassé ; aucun avant 500 habitants ni avant le 30ᵉ jour |
| T-DEM-17 | Couples et naissances | Sur 2 000 couples simulés : aucune naissance pour les couples homme-homme et les pères seuls ; taux femme-femme ≈ 0,35 × femme-homme (± 0,1) à âges égaux |
| T-DEM-18 | Réglage « Désactivés » | Aucun décès lié aux incidents ; les blessés graves restent |
| T-DEM-14 | Non-régression | test_menages, test_phase2, test_compat, test_run restent verts |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Échelle « 6 min = 1 an » | Un mois de budget = 10 ans de vie ; générations très rapides ; apparitions et disparitions fréquentes d'agents | Indicateurs démographiques par année démographique ; paramètre `DEMO_YEAR_DAYS` réglable ; création et retrait d'agents étalés (60 par image au plus, comme aujourd'hui, `citizens.gd:560`) |
| Décès liés aux incidents | Frustration du joueur, spirale (services débordés → décès → départs) | Plafond quotidien, période de grâce, blessés graves d'abord, réglage de difficulté, explication dans le journal |
| Effondrement ou explosion de population | Ville vide ou saturée | Arrivées plafonnées et liées aux logements libres ; naissances bornées par la place ; tests T-DEM-09 sur 24 mois |
| Granularité des ménages pondérés | Événements « en bloc » | Détachement binomial de `k` copies (§E.2) ; fusion mensuelle |
| Complexité personnes / agents | Erreurs de correspondance | Table `pid → indice` et contrôle de cohérence au chargement (`_save_problem` étendu) |
| Coût du traitement mensuel | À-coups | Lissage sur 30 jours (§F.1), mesure en phase 7 |
| Migration des anciennes sauvegardes | Âges tirés, donc pas d'origine réelle | Graine fixe, tranches respectées, test T-DEM-12 |
| Valeurs numériques | Toutes en [PI] | Calibrage par T-DEM-08 et T-DEM-09 ; ordres de grandeur Insee cités ci-dessous |

**Limites.**
- Les attractivités par quartier, l'emploi individuel, les logements distincts et les modulateurs de santé sont seulement **branchés** ici. Leur contenu relève des dimensions 5.2 à 5.7.
- Aucun calcul n'a été exécuté dans cette phase.

**Sources des ordres de grandeur** (consultées le 9 déc. 2026) :
- Insee, *Bilan démographique 2025* : https://www.insee.fr/fr/statistiques/8721209
- Synthèse de presse du même bilan (naissances 2025, mortalité infantile) : https://www.vidal.fr/actualites/37334-la-baisse-des-naissances-s-est-poursuivie-en-2025-en-france-les-deces-sont-desormais-plus-nombreux-insee.html
- Espérance de vie 2025 : https://www.maire-info.com/da%C2%A9mographie/en-2025-pour-la-premiere-fois-depuis-1945-il-y-a-eu-plus-de-deces-que-de-naissances-en-france-article-30371

---

## P. Points de décision

| ID | Question | Réponse du propriétaire (9 déc.) | Avis et conséquence |
|---|---|---|---|
| **P5.1-D1** | Échelle du temps démographique | **6 min = 1 an** (60 s × 6) | **Favorable**, en temps simulé (3 jours de jeu, 45 s à ×8) : une génération se voit en une session. Prix à payer : un mois de budget = 10 ans de vie, et toutes les durées de population sont exprimées en années démographiques (§C.1). **Confirmé le 9 déc.** |
| **P5.1-D2** | Décès | **Oui**, décès naturels **et** décès liés aux incidents mal secourus (incendie, criminalité, maladie, précarité), avec un juste milieu pour la jouabilité | Intégré (§C.4 bis) : décès seulement en cas de retard, plafonds, période de grâce, blessés graves d'abord, réglage de difficulté (défaut proposé : « Réduits »). La décision antérieure « pas de décès dans les secours » est **levée**. |
| **P5.1-D3** | Sexe et procréation | **Oui** ; couple femme-homme : procréation ; homme-homme : aucune ; femme-femme : procréation | Intégré (§C.3, C.6) : femme-femme à 0,35 × femme-homme [PI] ; part de couples de même sexe 3 % [PI, à vérifier] ; mère seule 0,10, père seul aucune. |

**Valeurs confirmées le 9 déc. 2026** (modifiables plus tard) :
- réglage par défaut des décès liés aux incidents : **« Réduits »** ;
- facteur femme-femme **0,35** ;
- part de couples de même sexe **3 %**.
