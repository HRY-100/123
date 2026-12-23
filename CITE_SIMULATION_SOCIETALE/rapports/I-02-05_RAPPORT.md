# I-02-05 — Arrivées et départs par ménage (lot L2)

Rédigé le 13 décembre 2026. **Audit validé le 15 déc. avec les recommandations, soit l'option A pour D-45 à D-51** (« Validez avec t recomandation »). Réalisation et tests aux §9 et suivants. **Le 15 déc., le propriétaire a validé l'intervention (« ○ »), puis choisi les recommandations pour D-52 à D-54 (« ● » : options A). Application et série finale au §14.** Les §1 à §8 sont l'audit, inchangé : aucun code du jeu n'y avait été modifié dans le projet.

## 1. État initial et point de restauration

- I-02-04c validée le 13 déc. avec l'option A pour D-44, étiquette `I-02-04c` (commit f207e64).
- Lancement : « lance l'audit d'I-02-05 (arrivées et départs par ménage) ».
- Point de restauration : `avant-I-02-05`, sur le commit f207e64.

## 2. Ce qu'on cherche

D'après la feuille de route (09 §I-02-05), 05_01 §C.7, §F.1 et §K, et 06 (P6-D1 A) :
- les arrivées et les départs deviennent des décisions de ménages, chacune avec une cause ;
- le flux agrégé (`inflow` et `outflow`) disparaît, ainsi que le retrait de ménages au hasard ;
- arrivées par jour = logements libres × 0,04 × attractivité, bornées à 40 ménages [PI]. Un ménage n'entre que s'il trouve un logement abordable ;
- départs, seulement sur décision d'un ménage :
  - taux d'effort excessif (règle existante) ;
  - chômage de tous les actifs depuis plus d'une année de vie (3 jours) : probabilité 0,25 par année de vie ;
  - satisfaction du logement sous 0,25 : probabilité 0,15 par année de vie ;
  - échecs répétés pour quitter le foyer ou après une séparation (déjà faits à I-02-04) ;
- départs pour chômage plafonnés à 2 % des ménages par année de vie. Les droits au chômage, comptés en mois, ne sont pas raccourcis ;
- garde-fou : la croissance de la ville sur 60 jours reste à ±15 % de celle de la révision 17 [PI] ;
- critères : chaque départ a une cause ; plafond respecté ; INV-01 vrai ; fin du lot L2 avec un rapport de lot.

## 3. Le traitement d'aujourd'hui

**Arrivées.**
- `city_life._advance_city`, à chaque image, fait évoluer une « demande d'installation » (`_settle_demand`) :
  - entrée = logements × 1,2 × attractivité, au prorata du mois ;
  - sortie = demande × 0,3 × (chômage × 2 + (0,4 − satisfaction) × 2), bornée entre 0 et 1, au prorata du mois ;
  - le tout borné par le nombre de logements.
- C'est la formule de la révision 17, au mot près (`city_life.gd:343-345` au commit bc000fd). Seul le nom a changé : `_residents` est devenu `_settle_demand` à I-02-02.
- `citizens._process_inner`, à chaque image, ajoute des ménages (60 au plus par image) tant que la population est sous la demande. `_add_household` choisit un profil et cherche un logement abordable ; sans logement, rien n'est ajouté.
- La démographie corrige la demande (D-14 A) : + naissances et partenaires venus d'ailleurs, − décès, enfants placés et départs.

**Départs.**
- Retrait au hasard : tant que la population dépasse la demande, des ménages pris au hasard partent (`_leave_one`), sans cause.
- Taux d'effort : au-delà de 60 % et sans logement moins cher, départ avec une chance sur deux (`consider_move`).
- Démolition : les ménages sans solution partent (`evict`).
- Démographie (I-02-04) : enfants placés, jeunes et personnes séparées après des échecs pour trouver un logement, avec un motif par ménage.

**Événements.** Ceux de la démographie sont émis ménage par ménage, avec `hid`, `bld` et un motif. Ceux de `citizens` sont agrégés, sans ménage : `arrivee`, `depart` et `demenagement` une fois par jour, `expulsion` par démolition. Le journal (`events.gd:362`) et la Gestion (`gestion.gd:1109`) les comptent.

**Ce qui n'existe pas encore.**
- Aucun événement `licenciement` : il vient avec le lot L3 (I-03-02). Un départ pour chômage ne peut donc pas encore être rattaché à une cause.
- Les droits au chômage comptés en mois viennent avec I-05-04.
- La satisfaction du logement prévue par 05_07 et 05_06 n'existe pas encore. Aujourd'hui, `b.sat` est la satisfaction du bâtiment (`city_life.gd`, vers la ligne 1395) : services, électricité, eau, chômage, trajet.

## 4. Mesures (sondes dans la copie)

Ville de référence (graine 77, environ 9 060 logements), partie de zéro habitant, jouée à ×8 en images réelles pendant 60 jours. Les pauses de dilemme de mission sont levées par la sonde (une par essai). Journaux dans `journaux_I-02-05/audit/`.

**Code actuel** (`flux_code_actuel_60j.log`).

| Jour | 10 | 20 | 30 | 40 | 50 | 60 |
|---|---|---|---|---|---|---|
| Population | 2 126 | 4 486 | 6 732 | 8 718 | 9 072 | 9 070 |

- Remplissage presque linéaire, environ 230 personnes (100 ménages) par jour, jusqu'au plein vers le jour 43.
- 4 772 ménages arrivés (9 888 personnes) ; aucun retrait au hasard, aucun départ pour taux d'effort.
- Départs de la démographie : 210 séparations, 57 décohabitations, 6 placements (en personnes).
- Chômage presque nul. Aucun ménage au chômage de longue durée.
- Une fois la ville pleine : environ 800 essais d'arrivée refusés par jour, faute de logement abordable. C'est la boucle par image qui réessaie.

**Prototype de 05_01 §C.7** (`prototype_C7.py`, `prototype_variante3_et_sondes.diff`) :
- arrivées une fois par jour, dans une étape d'horloge « arrivées » (priorité 45) ;
- flux agrégé et retrait au hasard coupés ;
- départs pour chômage et pour insatisfaction dans la démographie, ménage par ménage ;
- l'attractivité garde la formule actuelle.

Trois réglages ont été essayés. Une précision : `_housing` compte des places (des personnes), pas des logements. Le nombre de ménages s'obtient en divisant par la taille moyenne d'un ménage, 2,24 personnes (profils de `citizens`).

| Réglage | Jour 60 | Écart au code actuel |
|---|---|---|
| Dossier : libres × 0,04, 40 au plus, départs pour insatisfaction | 2 217 | −76 % |
| Libres × 0,04, 120 au plus, sans insatisfaction | 6 979 | −23 % |
| Logements × 0,04, 120 au plus, sans dépasser les libres, sans insatisfaction | 8 954 | −1,3 % |

- **Réglage du dossier** (`flux_C7_dossier_60j.log`) : 2 245 ménages arrivés et 1 379 partis pour insatisfaction (3 023 personnes). La ville plafonne entre 1 500 et 2 200 habitants. Deux causes :
  - 40 ménages par jour au plus, quand le code actuel en fait entrer 100 ;
  - le départ pour insatisfaction vide la ville.
- **Libres × 0,04, 120 au plus** (`flux_C7_plafond120_sans_insat_60j.log`) : les arrivées ralentissent à mesure que les logements se remplissent (82 ménages au jour 10, 19 au jour 60).
- **Logements × 0,04, 120 au plus** (`flux_C7_assiette_logements_60j.log`) :
  - population 2 114, 4 449, 6 687, 8 340, 8 958 et 8 954 aux jours 10 à 60, très proche du code actuel ;
  - 4 227 ménages arrivés (9 356 personnes), 4 départs pour taux d'effort ;
  - les 118 places qui restent vides ne trouvent pas preneur au loyer abordable ; il reste 49 refus par jour au lieu de 800.

**Satisfaction des bâtiments habités**, au jour 60, pondérée par les ménages, par tranches de 0,05 : 1 286, 284, 251, 340, 376, 460, 454, 326, 388, 354, 244, 124, 40, 57.
- 43 % des ménages vivent sous 0,25, dont 26 % sous 0,05.
- Une règle à 0,15 par année de vie sous 0,25 ferait donc partir une grande part de la ville. C'est ce que montre le réglage du dossier.

**Coût en jeu à ×8** (coût maximal par étape, réglage logements × 0,04) :
- « arrivées » : 14,5 ms, soit environ 120 µs par ménage arrivé. Il faut l'étaler sur plusieurs étapes ;
- pour comparaison : « ménages » 14,0 ms, « économie » 9,1 ms, tranches de démographie 6 à 9 ms ;
- « missions » : 38,5 ms. C'est le constat déjà fait à I-02-04c (D-43 A), hors de cette intervention.

**Départs pour chômage** (`sonde_chomage.gd`). Ville remplie à 4 000 habitants. Après 3 jours, une partie des bâtiments d'emploi est fermée (commerces, bureaux, industries), puis 12 jours à ×8.
- La moitié fermée (`chomage_moitie_fermee.log`) : il reste 4 663 emplois ; le chômage reste nul et personne ne part.
- 9 sur 10 fermés (`chomage_9_sur_10_fermes.log`) :
  - 1 860 emplois ; chômage de 35 % puis 28 % ;
  - environ 245 ménages (12 %) au chômage de longue durée à partir du 7e jour ;
  - 14 à 15 départs pour chômage par jour, pour un plafond d'environ 14 par jour (2 % par année de vie). Le plafond est atteint presque chaque jour, avec 1 à 15 ménages retenus ;
  - environ 12 arrivées par jour (attractivité à son plancher, 0,08) ; population stable vers 4 610.

## 5. Décisions à prendre

**D-45 — Nombre d'arrivées par jour**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Ménages arrivés = logements (places ÷ 2,24) × 0,04 × attractivité, 120 au plus [PI], sans dépasser les logements libres. Mesuré : −1,3 % au jour 60, dans le garde-fou de ±15 %. L'assiette change par rapport à 05_01 §C.7 (logements au lieu de logements libres) : à noter dans 05_01 |
| B | Formule du dossier : logements libres × 0,04 × attractivité, 40 au plus. Mesuré : −76 % au jour 60, hors du garde-fou |
| C | Logements libres × 0,04, 120 au plus. Mesuré : −23 % au jour 60, hors du garde-fou |

Dans les trois cas, l'attractivité garde la formule actuelle (satisfaction, emplois libres, chômage ; au moins 0,45 sous 300 habitants), et chaque ménage n'entre que s'il trouve un logement abordable.

**D-46 — Où placer les arrivées dans le jour**

| Option | Contenu |
|---|---|
| **A (recommandée)** | 4 étapes d'horloge, « arrivées 1/4 » à « 4/4 », à la priorité 45 (après la démographie, avant « flotte »). Chacune fait entrer un quart des arrivées du jour, soit environ 3,6 ms au plus. Résultats indépendants du nombre d'images. Effet : la liste des étapes du jour change, et `test_i0102` doit être adapté (D-51) |
| B | Une seule étape « arrivées » : 14,5 ms mesurés, une image entière à chaque jour |
| C | Le nombre du jour est calculé une fois, puis les ménages entrent au fil des images, comme aujourd'hui. Pas de nouvelle étape. Mais les résultats dépendent du nombre d'images : T-INT-09, qui tourne sans image, ne verrait plus d'arrivées |

**D-47 — Départs pour chômage**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Dans la démographie, ménage par ménage, le jour de son tiers. Quand tous ses actifs sont au chômage depuis plus d'une année de vie : départ avec une probabilité de 0,25 par année de vie. Plafond par jour : 2 % des ménages ÷ 3, arrondi au-dessus. Motif « chomage » ; `cause` à −1 tant que les événements `licenciement` n'existent pas (lot L3). T-INT-08 et le lien de T-OBL-03 avec `licenciement` sont reportés à I-03-02 |
| B | Comme A, mais avec un plafond compté sur l'année de vie entière, remis à zéro à chaque changement d'année. Les départs se regroupent en début d'année |
| C | Pas de départ pour chômage avant le lot L3, pour le faire d'un coup avec les licenciements |

**D-48 — Départs pour insatisfaction**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Reportés à I-07-01, quand la satisfaction du logement existera. Aujourd'hui, 43 % des ménages vivent dans un bâtiment sous 0,25 : la règle viderait la ville (mesuré : −76 % avec le réglage du dossier) |
| B | Appliqués comme au dossier, avec la satisfaction du bâtiment : seuil 0,25, probabilité 0,15 par année de vie |
| C | Appliqués avec un seuil plus bas, par exemple 0,05, et une probabilité plus faible. Valeurs non mesurées : il faudrait une nouvelle mesure avant la réalisation |

**D-49 — Ce que devient la demande d'installation (`_settle_demand`)**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Elle reste, comme « population attendue », sans flux agrégé. Elle suit la population : + arrivées et naissances, − départs et décès (D-14 A inchangée). En jeu, elle ne déclenche plus rien. Elle sert encore de consigne de remplissage aux outils, aux tests et aux anciennes sauvegardes : une ville de test fixée à 4 000 se remplit comme aujourd'hui. Les 20 fichiers qui l'utilisent (12 tests et 8 outils) restent inchangés, dont les contrôles exacts de `test_i0203` (ligne 309) et de `test_i0204` (lignes 452 et 620). Les sauvegardes gardent le même format |
| B | Elle disparaît. Il faudrait réécrire les 20 fichiers qui l'utilisent (12 tests et 8 outils), et changer le chargement des anciennes sauvegardes |

Un effet de A, à savoir : une ville de test qui tourne plusieurs jours reçoit aussi les arrivées du §C.7. Elle grandit donc au-delà de la consigne si des logements restent libres. Les contrôles touchés portent sur des invariants, pas sur la taille de la ville. La série le vérifiera.

**D-50 — Retrait au hasard et événements par ménage**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Le retrait au hasard est supprimé. Chaque arrivée émet un `arrivee` par ménage, avec `hid`, `bld` et le nombre de personnes. Chaque départ de `citizens` émet un `depart` par ménage, avec un motif : « effort » (taux d'effort) ou « expulsion » (démolition, avec `cause` = l'événement `expulsion`). Les envois agrégés de `_daily_moves` sont retirés. Le journal et la Gestion comptent alors des ménages, comme pour les départs de la démographie |
| B | Retrait au hasard supprimé, événements agrégés gardés. Les départs de `citizens` n'ont toujours ni ménage ni motif : le critère « chaque départ a une cause » n'est pas tenu |

**D-51 — Tests existants touchés (accord du propriétaire)**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Avec D-46 A, ajouter les 4 étapes « arrivées » à la liste de l'ordre du jour de `test_i0102`, comme D-44 A l'a fait pour la démographie. Aucun autre test modifié. `test_i0202` (partie 5) baisse la demande au jour 30 pour provoquer des départs : sans retrait au hasard, il n'y aura plus de départ, mais le contrôle (INV-01 chaque jour) reste valable. Je propose de le laisser tel quel et d'en faire un point ouvert |
| B | Ne pas toucher `test_i0102` : il échouera sur la liste des étapes jusqu'à une décision ultérieure |

## 6. Tests proposés (à faire après validation)

**Nouveau test `test_i0205` :**
- nombre d'arrivées d'un jour = formule de D-45 : borné à 120, jamais au-delà des logements libres, aucune arrivée sans logement libre ;
- chaque ménage arrivé habite un logement abordable et a son `arrivee` (`hid`, `bld`, personnes) ;
- plus aucun retrait au hasard : demande baissée de 1 000, aucun départ sans motif ;
- T-OBL-03 adapté (T-DEM-05) : 20 ménages au chômage depuis plus d'une année de vie, sans logement abordable, `run_days(9)`. Attendus :
  - des départs ont lieu, tous avec le motif « chomage » ou « effort » ;
  - au plus 2 % des ménages par année de vie ;
  - logement libéré, personnes retirées, liens et emplois rompus ;
  - le lien `cause` → `licenciement` est reporté à I-03-02 ;
  - droits non raccourcis : sans objet tant que les droits en mois n'existent pas (I-05-04) ;
- un ménage dont un actif a un emploi ne part pas pour chômage ;
- chaque `depart` de 30 jours de jeu a un motif connu ;
- INV-01 chaque jour pendant 30 jours ;
- coût : chaque étape « arrivées » sous 6 ms, comme le contrôle de D-42 ;
- ancienne sauvegarde sans demande enregistrée : la ville se remplit comme avant.

**Contre-épreuve**, défauts remis un par un : plafond ignoré, retrait au hasard rétabli, départ sans motif, arrivées au-delà des logements libres.

**Garde-fou de croissance** : `sonde_flux.gd`, 60 jours, contre la mesure du code actuel. Il est équivalent à la révision 17 pour les arrivées (§3). Écart attendu dans ±15 %.

**Série complète** un test à la fois, dont `test_run` et `test_phase2`, puis T-INT-09, fenêtre, saisie et contrôle du code. Puis le rapport de fin du lot L2.

## 7. Mesures exécutées pendant l'audit

Aucun test du projet n'a été lancé : le code n'a pas changé. Les sondes ont tourné une par une, dans la copie. Journaux dans `journaux_I-02-05/audit/` :
- `instrumenter_copie.py` : compteurs d'arrivées, de refus, de retraits au hasard et de départs pour taux d'effort, dans la copie ;
- `prototype_C7.py` : le prototype de 05_01 §C.7, avec ses réglages ;
- `prototype_variante3_et_sondes.diff` : l'état de la copie pour le réglage retenu, compteurs compris ;
- `sonde_flux.gd` : 60 jours à ×8, une ligne par jour, puis départs par motif, satisfaction et coûts ;
- `flux_code_actuel_60j.log`, `flux_C7_dossier_60j.log`, `flux_C7_plafond120_sans_insat_60j.log`, `flux_C7_assiette_logements_60j.log` ;
- `flux_code_actuel_essai_arret_jour18.log` : premier essai, arrêté au jour 18 par une pause de dilemme. La sonde lève depuis ces pauses ;
- `sonde_chomage.gd`, `chomage_moitie_fermee.log`, `chomage_9_sur_10_fermes.log` : départs pour chômage et plafond.

## 8. Points ouverts

- Rattacher les départs pour chômage à un `licenciement` (T-INT-08) : lot L3, I-03-02.
- Droits au chômage comptés en mois (P6-D1) : I-05-04.
- Départs pour insatisfaction : selon D-48, avec la satisfaction du logement d'I-07-01.
- `test_i0202`, partie 5 : la baisse de la demande ne provoquera plus de départs (D-51).
- Étape « missions » à 38 à 42 ms : constat de D-43 A, pour I-09-03.
- Après cette intervention : rapport de fin du lot L2.

## 9. Réalisation (après validation de l'audit)

**D-45 A et D-46 A — arrivées du jour** (`citizens.gd`, `city_life.gd`, `city_data.gd`).
- `city_life._advance_city` ne calcule plus que l'attractivité (formule inchangée), rangée dans `_attract`. Les lignes `inflow`, `outflow` et l'évolution de `_settle_demand` sont supprimées.
- 4 étapes d'horloge « arrivées 1/4 » à « 4/4 », priorité 45, juste après la démographie.
- `citizens.on_arrivals(q)` : l'étape 1/4 fixe le nombre du jour (`arrivals_wanted()`) ; chaque étape fait entrer son quart. Une étape rejouée, sautée ou dans le désordre ne fait rien, comme pour la démographie.
- `arrivals_wanted()` = places ÷ 2,24 × 0,04 × attractivité, arrondi, 120 au plus, sans dépasser les logements libres (places libres ÷ 2,24, arrondi au-dessus). Constantes `ARRIVAL_RATE`, `ARRIVALS_MAX`, `HH_MEAN_SIZE` [PI].
- Chaque ménage n'entre que s'il trouve un logement abordable (`_add_household`, règle inchangée).

**D-47 A — départs pour chômage** (`demography.gd`).
- Dans le traitement du ménage, après la naissance : si le ménage a des actifs, tous au chômage depuis plus d'une année de vie, chaque copie part avec une probabilité de 0,25.
- Plafond du jour, calculé au premier ménage concerné du jour : 2 % des ménages (copies comprises) ÷ 3, arrondi au-dessus. Au-delà, les ménages restent et sont comptés comme retenus.
- Tirages sur un générateur à part, « migrations » (registre), pour ne pas décaler les tirages de la formation des ménages. Une ancienne sauvegarde sans ce générateur le sème depuis la graine de la partie.
- Motif « chomage », `cause` à −1 (licenciements : lot L3). Un ménage parti n'a pas de transition le même jour.
- Compteurs de l'année et totaux (`unemp_gone`, `unemp_hh`, `unemp_capped` et leurs totaux), écrits à la suite du tableau « menages » de la sauvegarde. Une sauvegarde plus ancienne se relit avec des zéros. Le format ne change pas de numéro.

**D-48 A** : pas de départ pour insatisfaction (I-07-01).

**D-49 A — demande d'installation** : elle suit la population. Les arrivées l'augmentent (bornée par les logements) ; départs et décès la diminuent, comme avant. Le remplissage par image jusqu'à la demande reste, pour les outils, les tests et les anciennes sauvegardes. Ses arrivées ont le motif « consigne ».

**D-50 A — retrait au hasard et événements par ménage** (`citizens.gd`).
- Boucle de retrait au hasard supprimée.
- Un « arrivee » par ménage (`hid`, `bld`, personnes, motif « attractivite » ou « consigne »), seulement à partir du premier jour complet, comme les comptes d'avant.
- `leave_city(h, motif, src, cause)` : départ d'une copie, « depart » du ménage avec son motif, demande diminuée. Utilisé pour le taux d'effort (« effort ») et pour le chômage.
- Évacuation (`evict`) : l'événement « expulsion » est émis d'abord, puis un « depart » par ménage sans relogement, motif « expulsion », avec `cause` = l'événement « expulsion ».
- Les envois agrégés « arrivee » et « depart » de `_daily_moves` sont retirés ; « demenagement » reste agrégé. Le journal et la Gestion comptent toujours des ménages.

**D-51 A** : `test_i0102` (accord du 15 déc.) : les 4 étapes « arrivées » ajoutées à la liste de l'ordre du jour ; la fin de mois passe de la 13e à la 17e place. Aucun autre test existant modifié.

**Nouveau test `test_i0205`** (emplacement 7) : étapes de l'horloge ; pas de flux agrégé ; formule, plafond de 120, logements libres, attractivité au plancher ; événements « arrivee » ; demande d'installation ; étapes rejouées ou dans le désordre ; pas de retrait au hasard ; T-OBL-03 adapté (20 ménages au chômage de longue durée, 10 témoins avec un actif en emploi, 9 jours) ; plafond de 2 % avec la ville entière au chômage ; sauvegarde des compteurs ; départ pour taux d'effort ; évacuation avec cause ; coût des étapes « arrivées ».

## 10. Tests exécutés

Tous les journaux sont dans `journaux_I-02-05/`. Les essais ont tourné un à la fois.

**`test_i0205`** (`mise_au_point/`) : essai 1 à 27/30, à cause d'erreurs du test (les événements étaient lus dans la mémoire du bus, limitée à 256 ; un revenu nul ne limite pas le loyer). Corrigé avant tout passage retenu. Essais 2 et 3 : 30/30.

**Contre-épreuve** (`contre_epreuve/`, 5 défauts remis un par un dans une copie) : les 5 sont repérés.

| Défaut remis | Échecs de `test_i0205` |
|---|---|
| plafond des départs pour chômage ignoré | 3 |
| retrait au hasard rétabli | 1 |
| départ sans motif | 5 |
| logements libres ignorés | 2 |
| étapes rejouées acceptées | 2 |

**Série, partie 1** (`serie_2_diagnostic/`, 28 tests dans le projet, code d'avant les trois correctifs ci-dessous) : vert, sauf 5 tests.
- `test_i0105` : erreur de script, puis arrêt au bout de 25 minutes. Cause : mémoire du bus → D-52.
- `test_i0111` 24/25 : le rechargement de la sauvegarde automatique donnait 50 000 d'argent de plus. Cause : le palier « Grande ville » franchi pendant `run_days` sans image, donc payé au chargement. Corrigé (correctif 3).
- `test_i0203` 12/13 puis arrêt (T-DEM-01, naissance forcée). Il passe après les correctifs ; la cause de cet échec n'est pas établie.
- `test_i0204` 29/30 : deux chargements du même fichier divergent → correctif 2, puis D-53.
- `test_i0205` 29/30 : contrôle des 2 % trop strict (comparé aux ménages du départ). Le test compare maintenant à la somme des plafonds du jour.
- `test_audit` : `_end_of_day` 19,9 ms.

**Trois correctifs trouvés par la série** (dans le projet, sans modifier de test existant) :
1. **Attractivité lue au moment des arrivées** (`attractiveness()`), au lieu de la valeur gardée par la fin de journée. Avant, après le chargement d'une autre ville, la première journée lisait la valeur de l'ancienne. `test_i0204b` : 8/8.
2. **Plafond des départs pour chômage calculé au premier ménage concerné du jour**, et non dans le relevé. Sinon l'ancien traitement en un passage gardé dans `test_i0204c` n'avait pas de plafond. `test_i0204c` : 14/15 → 15/15.
3. **Statistiques de la ville refaites à l'étape « arrivées 1/4 » et à la fin de « 4/4 »**. Avant, elles dataient du dernier rafraîchissement par image (toutes les 0,5 s de temps réel) : les arrivées dépendaient du nombre d'images, et un palier franchi sans image était payé au chargement. `test_i0111` : 25/25.

**Après les correctifs**, tests relancés seuls (`mise_au_point/`) :
- `test_i0205` 30/30 ; `test_i0111` 25/25 ; `test_i0204b` 8/8 ; `test_i0204c` 15/15.
- `test_i0204` : passage 1, T-OBL-02 échoue une fois (le jeune ne trouve pas de logement) ; passage 2, T-OBL-02 passe mais « deux chargements » échoue (jour 2 : 8 540 contre 8 535) → D-53.
- `test_i0203` 36/40 : T-DEM-13 (19,91 ms) et T-DEM-09 (4,6 ‰), déjà connus ; « deux chargements » (D-53) ; T-DEM-16, petite ville passée à 1 521 habitants (D-54).

**Série, partie 2** (`serie/`) :
- T-INT-09 sans image : **IDENTIQUES**.
- `test_i0111_fenetre` : 9/9 sans affichage ; sous écran virtuel, essai 1 planté (plantage connu, voir plus bas), essai 2 7/7.
- Contrôle du code : 13 règles, 0 échec.
- `test_input` : plantage connu `propagate_notification()` (signal 11) en Flânerie. Dans le projet : 2 plantages sur 2. Dans la copie : nouveau code, 1 plantage sur 1 ; code d'avant (`avant-I-02-05`), 38/38 puis 1 plantage. Le code d'avant plante aussi : ce n'est pas un effet d'I-02-05. Même message 5 fois pendant cette série, `test_i0111_fenetre` compris.

**Garde-fou de croissance** (`realisation/`, sonde `sonde_croissance.gd`, même ville que l'audit, graine 77, dans la copie) :
- 1er essai à ×8 : colonnes d'arrivées et de départs fausses (la ligne d'un jour était écrite avant les étapes « arrivées »). Arrêté au jour 39. Script corrigé : la ligne attend que l'horloge ait fini le jour.
- Ajout au script, pour les essais seulement : `--vitesse` (×8 par défaut, ×10, ×20 ou ×40 possibles) et `--minutes` (arrêt après ce temps réel). Le jeu n'est pas modifié.
- 2e essai à ×8, arrêté au jour 13 pour passer à ×20 : population identique à l'essai ×20 aux jours 6 à 9 et 13.
- **Essai à ×20, 5 minutes : 51 jours.** Population 8 982 au jour 51, pour 9 072 logements (99 %). La mesure de l'audit était 9 070 au jour 60 ; la borne basse (−15 %) est 7 710 : **critère tenu**. 4 117 ménages arrivés (9 238 personnes), tous par attractivité. 62 départs : 57 séparations, 5 placements, aucun pour chômage (chômage sous 4 % après les premiers jours). Aucun jour dont les étapes ont débordé sur le suivant.
- ×20 contre ×8 : moins de 0,5 % d'écart de population sur les 30 premiers jours.
- **Essai à ×40, 2 minutes** (`sonde_croissance_x40_essai.log`) : 41 jours, environ 3 s par jour, aucun jour débordé. Population 8 525 au jour 41, soit 1,1 % de moins qu'à ×20 (8 617). L'écart vient de ce qui tourne encore en temps réel (effets de la ville, voir D-53). ×40 convient pour les essais de croissance, pas pour comparer à l'unité près.

**Coûts** (plus longue durée de chaque étape, essai à ×20) : arrivées 1/4 à 4/4 : 5,6 ; 2,2 ; 3,4 ; **7,6 ms**. Démographie 4,4 à 5,0 ms. « Ménages » 10,1 ms, « économie » 7,7 ms, « missions » 40,9 ms (hors I-02-05). L'étape « arrivées 4/4 » dépasse les 6 ms prévus dans cette ville de 9 000 habitants, à cause du recalcul des statistiques (correctif 3). Dans `test_i0205`, elle reste sous 6 ms.

## 11. Critères d'acceptation (09 §I-02-05)

| Critère | État |
|---|---|
| Chaque départ a une cause (motif) | tenu : `test_i0205`, contre-épreuve défaut 3 ; essai ×20 : motifs connus seulement |
| Plafond des départs pour chômage respecté | tenu : `test_i0205` (ville entière au chômage) |
| INV-01 vrai | tenu dans `test_i0205` et la série |
| Croissance dans ±15 % de la mesure de l'audit | tenu (essai à ×20) |
| Tests existants verts | **non** : `test_i0105` (D-52), `test_i0203` et `test_i0204` (D-53, D-54) ; échecs connus de `test_i0203` (T-DEM-13, T-DEM-09) |
| Coût de chaque étape « arrivées » ≤ 6 ms | tenu dans `test_i0205` ; 7,6 ms une fois à 9 000 habitants (§13) |


## 12. Décisions D-52 à D-54 (série : tests existants touchés)

**D-52 — Mémoire du bus d'événements (`test_i0105`)**

Constat : le bus ne garde que les 256 derniers enregistrements (`events.gd`, `GARDE`). Avec un « arrivee » par ménage (D-50 A), jusqu'à 120 par jour, les plus anciens sortent en moins de 3 jours. `test_i0105` lit le premier enregistrement publié 3 jours plus tôt : il n'y est plus, erreur de script, puis le test s'arrête au bout de 25 minutes (`serie_2_diagnostic/test_i0105.log`).

| Option | Contenu |
|---|---|
| **A (recommandée)** | Porter `GARDE` de 256 à 4 096 enregistrements. Aucun test modifié. Quelques mégaoctets de mémoire au plus. Les causes (INV-10) restent retrouvables sur plusieurs jours |
| B | Garder 256 et modifier `test_i0105` : contrôler la priorité du dernier enregistrement publié au lieu du premier |

**D-53 — Arrivées et images : deux chargements du même fichier (`test_i0203`, `test_i0204`)**

Constat : l'attractivité lit la satisfaction moyenne des bâtiments. Celle-ci est recalculée par les « effets de la ville » une fois par seconde de temps réel (`game_scene.gd`, `_effects_acc`), pas par l'horloge du jeu. Quand des images passent entre les jours, le nombre d'arrivées dépend donc du temps réel écoulé. Deux chargements du même fichier, joués avec 2 images entre chaque jour, divergent dès le 2e jour de quelques habitants (par exemple 8 540 contre 8 535). Sans image (T-INT-09), le résultat est identique (§10). Avant I-02-05, rien dans les comptes de la démographie ne dépendait de la satisfaction : ces deux contrôles passaient.

| Option | Contenu |
|---|---|
| **A (recommandée)** | Garder l'attractivité telle quelle. Modifier les deux contrôles « deux chargements du même fichier » de `test_i0203` et `test_i0204` pour qu'ils jouent les 3 jours sans image, comme T-INT-09. L'intention du contrôle (un chargement ne dépend que du fichier) est gardée. La dépendance au temps réel disparaîtra avec la satisfaction d'I-07-01 |
| B | Retirer la satisfaction de l'attractivité jusqu'à I-07-01. Les tests restent inchangés, mais la formule change : croissance à mesurer de nouveau contre le garde-fou de ±15 % |
| C | Ne rien changer : les deux contrôles échouent ou réussissent selon le temps réel |

**D-54 — Petite ville de T-DEM-16 (`test_i0203`)**

Constat : T-DEM-16 a besoin d'une ville de moins de 500 habitants pendant 30 jours. Avec les arrivées du §C.7, elle passe à 1 521 habitants au jour 31, et le contrôle « sous 500 habitants, aucun décès lié aux incidents » ne s'applique plus. C'est l'effet signalé à D-49 ; l'audit disait à tort que les contrôles touchés ne portaient que sur des invariants.

| Option | Contenu |
|---|---|
| **A (recommandée)** | Une ligne dans `test_i0203`, au début de ce bloc : `attract_force = 0` (aucune arrivée par attractivité pendant l'essai), remis à −1 ensuite |
| B | Laisser le test tel quel : le contrôle échoue |

## 13. Points ouverts

- Rattacher les départs pour chômage à un `licenciement` (T-INT-08) : lot L3, I-03-02.
- Droits au chômage comptés en mois (P6-D1) : I-05-04.
- Départs pour insatisfaction (D-48) et satisfaction recalculée par l'horloge : I-07-01. D'ici là, les arrivées dépendent un peu du temps réel quand des images passent (D-53).
- `test_i0202`, partie 5 : la baisse de la demande ne provoque plus de départs (D-51).
- Étape « arrivées 4/4 » : 7,6 ms une fois à 9 000 habitants, à cause du recalcul des statistiques. À reprendre si besoin quand les statistiques passeront à l'horloge.
- Étape « missions » à 41 à 50 ms (essais ×20 et ×40) : constat de D-43 A, pour I-09-03.
- Plantage intermittent `propagate_notification()` de `test_input` : présent avec et sans I-02-05 ; recherche de la cause dans une intervention à part (décision déjà prise).
- Colonne « attract » de la sonde : elle affiche la valeur gardée par la fin de journée, pas celle lue par les arrivées. Sans effet sur les comptes.
- Après la validation : appliquer D-52 à D-54, relancer la série, étiquette `I-02-05`, puis rapport de fin du lot L2.

## 14. Décisions D-52 à D-55 appliquées, fin de série

Le 15 déc., le propriétaire a répondu « ● » : **D-52 A, D-53 A, D-54 A** (commit d4daa40). Puis **D-55 A**, après la série.

- D-52 A : `GARDE` 256 → 4 096 (`events.gd`).
- D-53 A : dans `test_i0203` et `test_i0204`, les deux chargements et leurs 3 jours sont joués arbre en pause, comme T-INT-09.
- D-54 A : `attract_force = 0` pour la petite ville de T-DEM-16, remis à −1 ensuite.
- D-55 A : `attract_force = 0` pendant la naissance forcée de T-DEM-01, remis à −1 ensuite. Cause trouvée dans la série finale : une naissance demande une place libre dans le logement (`demography.gd:935`), et les arrivées (environ 100 ménages par jour) peuvent remplir l'immeuble du couple pendant les 3 jours. C'est l'échec de T-DEM-01 « non établi » du §10.

**Série finale** (`journaux_I-02-05/serie_finale/`, dans le projet, un test à la fois) :
- `test_i0204` seul après D-53 : 30/30 (`decisions/test_i0204_D53.log`).
- Partie 1, 28 tests : tous verts sauf `test_i0203`, arrêté à T-DEM-01 (12 réussis, 1 échec) → D-55. `test_i0105` 22/22 (D-52) ; `test_i0204` 30/30 ; `test_i0111` 25/25 ; `test_i0205` 30/30 ; `test_audit` `_end_of_day` 21,0 ms.
- T-INT-09 sans image : IDENTIQUES.
- `test_i0111_fenetre` sans affichage à ×1 : arrêté à la demande du propriétaire, pour un essai à ×40 (option `--vitesse` ajoutée au test, ×1 par défaut). L'essai à ×40 a été arrêté depuis l'application presque à la fin, sans échec jusque-là.
- Non faits ici : `test_i0111_fenetre` avec fenêtre, `test_input`, contrôle du code, `test_i0203` après D-55. **Le propriétaire les lance sur son PC** avec le nouveau menu `MENU_TESTS.bat`.

**Menu des tests** (`MENU_TESTS.bat`, `outils/menu_tests.ps1`) : série complète, lot L2, un test au choix, T-INT-09, fenêtre réduite (×1, ×40, avec fenêtre), `test_input`, sonde de croissance (×8, ×20, ×40), contrôle du code. Journaux dans `journaux_tests\<date_heure>\`, nom du compte Windows masqué, copie des sauvegardes du jeu avant les tests. Essayé ici avec PowerShell 7 pour Linux (syntaxe, `test_i0101` 10/10, journal et résumé) ; jamais lancé sous Windows.

Reste : résultats du PC, puis étiquette `I-02-05` et rapport du lot L2.

