# I-02-02 — Ménages pondérés et population unique (lot L2, démographie)

Rédigé le 13 décembre 2026. **Validée le 13 déc. avec l'option A pour D-13** (« Validez I-02-02 avec l'option A pour D-13 »). Les retouches D-13 sont appliquées dans le projet ; ensuite, `test_menages` 20/20 et `test_i0108` 35/35 dans le projet. Étiquette `I-02-02`.

## 1. État initial et point de restauration

- I-02-01 validée le 13 déc. (« Validé, lance I-02-02 »), étiquette `I-02-01`.
- Point de restauration : `avant-I-02-02`, sur le commit fdef350.

## 2. Audit (lecture seule)

**Ce que demande la feuille de route (09 §5, décision D3).**
- La population est la somme des ménages pondérés (Σ taille × poids).
- Les groupes anonymes et toute écriture de `_residents` disparaissent.
- Au-delà de 10 000 agents, des ménages pondérés remplacent les groupes ; la sauvegarde gagne une colonne `weight` ; étape 5 de la migration.
- Tests : T-DEM-07, T-DEM-10, INV-01 (activé), `test_menages` mis à jour.
- Critères : INV-01 vrai chaque jour ; aucune écriture de `_residents` (règle C-05 du contrôle du code) ; population migrée = ancien `residents` à ± 1 ménage.
- Parade au risque : comparaison avec la révision 17 à ± 1 %.

**Comment la population marche aujourd'hui.**
- `_residents` (`city_data.gd:926`) est un nombre à virgule : le chiffre officiel de la population.
  - Il monte et descend par un flux d'attractivité : arrivées selon les logements, le moral et l'emploi ; départs selon le chômage et le moral (`city_life._advance_city`, l. 425-427).
  - `_pop`, affiché partout, en est la partie entière (`city_life.gd:59-61`).
- Les ménages **suivent** ce chiffre : `citizens._process_inner` (l. 771-783) en ajoute tant qu'ils sont moins nombreux que `_residents`, et en retire au hasard quand ils sont trop.
- `_residents` est écrit à 3 autres endroits : départ d'un ménage étranglé par son loyer (`citizens.gd:541`), expulsion (`city_build.gd:813`), chargement (`game_scene.gd:1341-1357`).
- Au-delà de 10 000 agents, le surplus devient des **groupes anonymes** : `grp_total = _residents − agents`, répartis entre immeubles selon la place libre (`_recompute_groups`, l. 741). Ils n'ont ni ménage, ni âge, ni identité ; leur emploi est une part globale.
- `_residents` est **lu** à 9 endroits, surtout comme taux d'occupation (`_residents ÷ _housing`) : couverture des services (`city_life.gd:1443`), entretien (l. 109), incidents (`dispatch.gd:178`), missions (`missions.gd:485`), Gestion (l. 1062 et 1080), diagnostic (`game_scene.gd:1753`).

**Constat principal : des habitants « fantômes ».**
- Quand aucun ménage ne trouve de logement à sa portée, `_add_household` échoue, mais `_residents` continue de monter. La population affichée dépasse alors le nombre de personnes qui existent.
- Sauvegardes de référence :
  - `ville_8` : 4 217 affichés, 4 217 personnes, aucun écart ;
  - `ville_6` : **4 001 affichés, 2 931 personnes, soit 1 070 fantômes (27 %)**, alors qu'on est loin des 10 000 agents.
- Ces fantômes ne sont dans aucun logement : `home_count` ne les compte pas, et ils ne travaillent pas, puisqu'ils ne sont ni agents ni groupes.
- Avec une population égale à la somme des ménages, ils doivent devenir de vrais ménages à la migration (07_01 §7.3, étape 5). Pour les parties futures, cela change ce que voit le joueur : une ville dont les logements sont trop chers n'affichera plus d'habitants qui n'existent pas. C'est le but de la décision D3. Mais la comparaison à ± 1 % avec la révision 17 ne peut tenir que sur une ville sans fantômes, comme `ville_8`.

**Contrainte de calendrier.** Les arrivées et les départs par décision de ménage, avec une cause, sont prévus en I-02-05. Entre I-02-02 et I-02-05, il faut quelque chose pour décider combien de ménages arrivent ou partent : c'est la décision D-10.

**Les personnes et les agents.** Aujourd'hui, une personne est un agent : elle a un logement, un emploi et des trajets à chaque image. 05_01 §E.1 sépare les deux : des tables pour toutes les personnes, d'autres pour les agents visibles (10 000 au plus), avec un lien entre elles. Seuls les ménages de poids 1 peuvent avoir des agents. C'est la décision D-11.

**`test_menages`** contient 4 contrôles sur les groupes anonymes, qui vont disparaître : « groupes = population − agents », « habitants par immeuble : somme = population », « chômage comparable entre agents et groupes », et la mise en place par `g._residents = 4000.0`. Modifier un test existant demande votre accord : c'est la décision D-12.

## 3. Décisions

Accordées le 13 déc. (« oui vasy, je prends tes recommandations ») :
- **D-10 A** : le flux d'attractivité devient une demande d'installation (`_settle_demand`) ; la population est la somme des ménages.
- **D-11 A** : personnes sans agent dans les mêmes tables, ménages pondérés par `weight`, fusion tous les 3 jours.
- **D-12 A** : les 4 contrôles des groupes de `test_menages` sont adaptés aux ménages pondérés, sans changer leur intention.

Nouvelle décision : **D-13** (§8), sur d'autres tests existants que l'intervention fait échouer.

## 4. Réalisation

Quatre commits après `avant-I-02-02`, plus deux correctifs trouvés par la série :
- 9c6f7ba, étape 1 (D-10 A) ;
- b47157c, étapes 2 et 3 (D-11 A, migration, réparation) ;
- e7df88c, étape 4 (`test_i0202`, `test_menages` D-12 A, règle C-05 active) ;
- 8a02c92, correctif : la sauvegarde ne touche plus `_pop` ;
- c416405, correctif : au chargement, les effets utilisent la population de la ville chargée.

**Population et demande (D-10 A).**
- `_residents` devient `_settle_demand`. Même formule d'arrivées et de départs, bornée par les logements, mais ce n'est plus la population.
- La population affichée, `_pop`, est la somme des ménages : `citizens.total()` = Σ taille × poids. Elle est mise à jour à chaque image.
- Les ménages arrivent tant que la population est sous la demande et qu'ils trouvent un logement à leur portée ; ils partent quand elle la dépasse.
- Les lecteurs de `_residents` (occupation, clientèle des commerces, incidents, missions, Gestion, diagnostic) lisent `_pop`.
- La sauvegarde écrit `pop` (somme des ménages) et `settle_demand`. Une ancienne sauvegarde reprend sa clé `residents` comme demande.
- Règle C-05 du contrôle du code active : aucune écriture de `_residents` (12 règles actives).

**Ménages pondérés (D-11 A), `citizens.gd` et `households.gd`.**
- Une seule table de personnes : les agents en tête (indices 0 à `count` − 1), les personnes sans agent ensuite (jusqu'à `n_pers` − 1). Seules les premières ont des trajets.
- Chaque ménage a un poids (`weight`, 1 ou plus) et un jour de formation (`formed`, −1 pour les ménages d'avant I-02-02). Un ménage avec agents a toujours le poids 1.
- Au-delà du plafond d'agents (10 000), les nouveaux ménages sont sans agent. Si le plafond baisse, des ménages d'agents passent sans agent.
- Les comptes des personnes sans agent sont tenus à chaque changement, pondérés : habitants, actifs, employés, par immeuble et au total.
- **Fusion tous les 3 jours** : les ménages sans agent identiques (même logement, même profil, mêmes tranches d'âge à 5 ans près et mêmes statuts) n'en font plus qu'un, de poids égal à la somme. Plafond : 20 000 ménages enregistrés (`HH_RECORDS_MAX` [PI]) et 120 000 personnes.
- **Départs et déménagements** : un départ retire une copie (poids − 1) ; un déménagement détache une copie, qui devient un nouveau ménage. Au plus 20 copies décident par appel.
- **Emplois des personnes sans agent** : pondérés, avec une marge d'une demi-copie pour ne pas osciller.
- Statistiques des ménages (revenus, loyers, taux d'effort, aide sociale) : pondérées. Les médianes pondérées ne servent que s'il existe un poids différent de 1 ; sinon, le calcul est celui d'avant.
- Les groupes anonymes et leur répartition par part (`_recompute_groups`) sont retirés.

**Migration, étape 5 (07_01 §7.3)**, pour toute sauvegarde sans poids (format 10 ou format 11 d'avant I-02-02) :
- les ménages existants reçoivent le poids 1 ;
- les habitants comptés sans ménage (écart entre l'ancien `residents` et les personnes) deviennent des ménages ;
- leur composition est tirée parmi les ménages existants (tirage fixé par la graine de la ville, donc reproductible) ;
- ils sont logés au prorata de la place libre, avec agents tant que le plafond n'est pas atteint, pondérés au-delà ;
- ce qui ne trouve pas de place est compté comme parti de la ville dans le rapport de chargement.

La réparation au chargement connaît les nouveaux champs : un ménage qui mêle agents et personnes sans agent est refusé, et un poids invalide est ramené à 1.

**Interface.**
- Gestion, tableau « Ménages » : le nombre de ménages est pondéré, avec une ligne « Habitants des ménages pondérés ».
- Fiche d'un immeuble : ménages, revenus et loyers pondérés, avec la ligne « dont N habitants suivis en ménages pondérés ».

**Tests du projet.**
- Nouveau : `test_i0202`, 19 contrôles.
- `test_menages` adapté selon D-12 A.

## 5. Tests

**Proposés par la feuille de route :** T-DEM-07, T-DEM-10, INV-01 activé, `test_menages` mis à jour, comparaison avec la révision 17 à ± 1 %. **Tous exécutés.**

**`test_i0202` : 19/19** (`journaux_I-02-02/serie/test_i0202.log`).
- **Migration de `ville_6`** :
  - 2 931 personnes dans le fichier ; 1 072 habitants sans ménage deviennent 490 ménages, tous avec agents ;
  - population 4 003 pour 4 001 attendus, soit moins d'un ménage d'écart ;
  - aucun logement au-delà de sa capacité, tous les ménages logés ;
  - nouvelles personnes datées dans leur tranche, sans emploi, identifiants uniques ;
  - migration reproductible.
- **`ville_8`**, qui n'a pas d'habitants fantômes : mêmes 4 217 personnes, poids 1, toutes avec agent.
- **Grande ville** (`ville_8` avec 200 000 `residents` demandés et un plafond de 2 000 agents) :
  - 8 233 personnes enregistrées, 3 690 ménages dont 368 pondérés ;
  - population 9 100, soit la capacité des logements ;
  - 190 900 habitants sans place, comptés comme départs dans le rapport ;
  - la réparation ne retouche rien.
- **T-DEM-10** : mêmes villes construites avec un plafond de 500 agents (B) et sans plafond (A), 3 paires alternées.
  - Dans B : 500 agents et 3 587 personnes sans agent ; population exacte ; comptes pondérés exacts.
  - Fusion : 1 797 → 1 784 ménages, population inchangée (4 087).
  - Moyennes de 3 villes, B par rapport à A : population −0,2 %, part d'adultes −0,8 %, emploi −0,1 %, revenu médian −1,6 %, taille des ménages −0,5 %. Tout est dans les ± 2 %.
  - Chômage comparable entre agents et personnes sans agent.
- **Expulsion** d'un immeuble à ménages pondérés : 12 habitants, 5 sans solution ; immeuble vidé, comptes exacts.
- **T-DEM-06** : rechargement avec 0 personne et 0 ménage différents (avec ou sans agent, poids, formations) ; population 4 087 → 4 087.
- **T-DEM-07 / INV-01** : population affichée = Σ taille × poids **chacun des 100 jours**. La population passe de 3 006 à 4 500, avec une demande relevée aux jours 30 et 60 ; 2 018 ménages à la fin.

**`test_menages` (D-12 A) : 20/20** dans la copie qui porte aussi les retouches D-13 (§8). Dans le projet tel quel : 12/20 ; les 8 échecs sont ceux que traite D-13.

**Comparaison avec l'ancien code à ± 1 %** (`journaux_I-02-02/comportement/`).
- Même ville, `ville_8` (sans fantômes, comme prévu au §2), chargée puis 30 jours.
- Deux passages avec le code d'avant I-02-02 (étiquette `avant-I-02-02`), deux avec le nouveau.
- 12 indicateurs comparés jour par jour : demande, population, personnes, ménages, actifs, employés, chômage, satisfaction, argent, revenu et loyer médians, bâtiments.
- **Premier passage de chaque code : tous à ± 1 %.**
  - Population, personnes, ménages, actifs et emplois sont identiques chaque jour : 4 217 habitants, 1 837 ménages, 2 580 emplois.
  - Argent final : 455 516,73 → 455 516,72.
  - Chômage : au plus 0,08 point d'écart ; satisfaction : 0,04 point.
- **Second passage du nouveau code : une satisfaction « hors bornes ».**
  - La même baisse de satisfaction (0,307 → 0,191, pendant 3 jours) est relevée un jour plus tôt (jours 6 à 8 au lieu de 7 à 9) ; d'où un écart de 11,6 points ce jour-là.
  - Cause : le relevé ne tombe pas toujours au même moment du cycle des effets. Ce cycle avance au rythme des images réelles, pas des jours simulés.
  - Les deux passages de l'ancien code montrent la même sensibilité, en plus petit (0,01 point au jour 22).
  - Argent final de ce passage : 1 € d'écart.
  - Je n'y vois pas de différence de modèle.

**Série complète** (journaux : `journaux_I-02-02/serie/`, un test à la fois).
- Elle tourne dans une copie du projet. Le code du jeu y est identique ; seuls les tests portent les retouches proposées en D-13. Sans elles, 13 tests de la série s'arrêteraient sur `g._residents` (§8).
- Deux défauts trouvés en cours de série, corrigés, puis série relancée en entier (§7).
- Après les deux correctifs :
  - socle 15/15, i0101 10/10, i0102 15/15, i0103 15/15, i0104 17/17, i0107 9/9 ;
  - i0105 22/22, i0106 23/23, i0108 35/35, i0109 20/20, i0110 8/8, **i0111 25/25**, i0201 24/24, **i0202 19/19** ;
  - `test_etat` RÉUSSI, `test_run` et `test_compat` FIN ;
  - ménages 20/20, phase 2 18/18, phase 3b 26/26 ;
  - `test_audit` : `_end_of_day` 21,3 ms, `_end_of_month` 3,5 ms (19,9 et 3,4 en I-02-01 ; 20,1 et 3,5 au premier passage de cette série) ;
  - T-INT-09 : IDENTIQUES ;
  - `test_i0111_fenetre` : 9/9 sans affichage, 7/7 sous écran virtuel ;
  - contrôle du code (projet) : 12 règles, 0 échec.
- **`test_phase3`, une fois sur dix : un ou deux employeurs « trop pleins ».**
  - Échecs : dans la série relancée (17/19), puis au 3ᵉ passage suivant (17/19). Le contrôle « employeurs et écoles cohérents » trouve 1, puis 2 employeurs au-delà de leurs postes + 10 % + 1 ; le même écart persiste après le rechargement.
  - Réussites : 18 autres passages du nouveau code, dont 4 isolés, 6 alternés avec l'ancien code et 6 enchaînés après `test_phase2` ou `test_phase45`. Soit 2 échecs sur 20.
  - Ancien code (`avant-I-02-02`), même machine : 9 passages, 9 réussites.
  - Je n'ai pas trouvé de mécanisme. La logique des postes n'a pas changé, et tous les habitants de ce test ont un agent : aucun ménage pondéré, part des postes égale à 1.
  - Hypothèse non vérifiée : un employeur en feu ou en travaux voit ses postes tomber à 0. Ses salariés ne sont libérés qu'au contrôle du jour suivant ; entre-temps, il compte comme trop plein. Cela vaut pour l'ancien code aussi.
  - La version de diagnostic, qui affiche le détail d'un tel employeur, n'a jamais rencontré le cas en 10 passages.
  - Point ouvert (§9).
- **`test_phase45`, une fois sur sept : pas d'accident produit.** Dans la série relancée (27/29), 20 essais n'ont pas créé d'accident (« case −1, 0 épave »), d'où aussi l'échec du contrôle suivant, « la police dégage la chaussée ». Les 6 passages suivants ont réussi (29/29). Un accident demande une voiture sur un carrefour au bon moment ; le trafic dépend du rythme des images.
- `test_input` : plantage connu (`propagate_notification()` depuis un autre fil, puis signal 11) en Flânerie, après 36 contrôles réussis. C'est le défaut d'avant L2, déjà relevé en I-02-01.

**Contre-épreuve** (3 défauts volontaires dans la copie, fichiers remis ensuite et vérifiés identiques ; `journaux_I-02-02/contre_epreuve/`) :
- **(a) une personne sans agent ajoutée sans être comptée** (`grp_total`) : `test_i0202` 12/19, 7 échecs, tous sur la cohérence des comptes. Population exacte (T-DEM-10), fusion, agrégats, expulsion, rechargement, T-DEM-07 chaque jour (« population 494 ≠ Σ taille × poids 9 130 ») et comptes après 100 jours.
- **(b) étape 5 de la migration sautée** : le premier contrôle échoue (« 2 931 personnes dans le fichier, 2 931 après »). Le test s'arrête ensuite sur une erreur de script, puisque la sauvegarde migrée n'a pas le champ `agents`. Le défaut est repéré au bon endroit, mais le test ne va pas au bout dans ce cas.
- **(c) une écriture de `_residents` réintroduite** dans `city_life.gd` : la règle C-05 la repère (1 occurrence, 1 échec sur 12 règles).
- Les trois fichiers ont été remis depuis le projet et sont identiques (vérifié avec `cmp`, puis `diff -r` sur tout `bench/`).

## 6. Critères d'acceptation

| Critère (09 §5) | Résultat |
|---|---|
| INV-01 vrai chaque jour | Oui : 100 jours sur 100 (T-DEM-07), et à chaque contrôle de `test_i0202` |
| Aucune écriture de `_residents` (C-05) | Oui : règle active, 0 occurrence ; la contre-épreuve montre qu'elle repère une écriture |
| Population migrée = ancien `residents` à ± 1 ménage | Oui : `ville_6`, 4 003 pour 4 001 ; `ville_8`, 4 217 pour 4 217 |
| Comparaison avec la révision 17 à ± 1 % | Oui sur `ville_8`, au premier passage de chaque code ; le second passage du nouveau code décale d'un jour une baisse de satisfaction (§5) |
| Ménages pondérés au-delà du plafond d'agents | Oui : T-DEM-10, fusion, expulsion, rechargement |

## 7. Constats

**Deux défauts de l'intervention, trouvés par `test_i0111` et corrigés.**
1. **La sauvegarde modifiait `_pop`.** Une partie avec sauvegarde automatique différait donc d'une partie sans (538 754 / 538 751 caractères après 70 jours). Correctif 8a02c92 : la sauvegarde calcule la somme sans la stocker.
2. **Au chargement, la clientèle des commerces était calculée avec la population de la partie précédente.**
   - Le chargement recalcule les effets de la ville avant les statistiques. L'ancien code lisait alors `residents`, déjà lu dans le fichier ; le nouveau lisait `_pop`, qui n'était pas encore à jour.
   - Effet : deux chargements de la même sauvegarde donnaient deux parties différentes dès le 2ᵉ jour (trésorerie et activité des entreprises).
   - Correctif c416405 : `_pop` reçoit la somme des ménages chargés juste avant ce calcul. C'est l'équivalent exact de l'ancien comportement.
   - Vérifié par deux chargements successifs, identiques au caractère près après 0 et 1 jour, puis par `test_i0111` 25/25.

**Un défaut plus ancien, non corrigé (hors du périmètre).**
- Au même moment du chargement, `_housing` (nombre de logements) est encore celui de la partie précédente : l'ancien code divisait déjà `residents` par cette valeur.
- Juste après le démarrage, il vaut 0, et la clientèle calculée au chargement est démesurée jusqu'au calcul suivant, une seconde plus tard.
- Je ne l'ai pas corrigé : c'est un comportement de la révision 17, et la corriger changerait des parties existantes. Je le propose en point ouvert (§9).

**Ce qui change pour le joueur.**
- Une ville aux logements trop chers n'affiche plus d'habitants qui n'existent pas. La population est celle des ménages logés ; la demande d'installation peut la dépasser.
- À l'ouverture d'une ancienne sauvegarde à habitants fantômes, ils deviennent de vrais ménages, logés, datés et sans emploi. Le rapport de chargement le dit.
- L'aide sociale et les statistiques des ménages sont pondérées.
- Gestion et la fiche d'immeuble ont des libellés nouveaux.

**Détails techniques notés.**
- La fonction qui déplace une personne dans la table (`_move_record`) nomme ses paramètres comme le fragment permis par la règle C-13 (`_age[i] = _age[last]`).
- La fusion ne touche que les ménages sans agent ; leur jour de formation est celui du plus ancien.

## 8. Décision D-13 — retouches d'autres tests existants (option A accordée)

**Le constat.** 14 fichiers de `outils/tests/` utilisent `g._residents`, qui n'existe plus :
- 6 fichiers de la série l'écrivent pour fixer la population visée : `ville_ref.gd`, `test_phase2`, `test_phase3`, `test_phase3b`, `test_phase45`, `test_audit`.
- `ville_ref.gd` est la ville de référence de 8 autres tests (socle, i0101 à i0107). Il porte ce commentaire : « écriture tolérée ici … disparaît à I-02-02 ».
- 8 outils de mesure ou de capture : `capture_fx`, `capture_ville`, `comparaison_30j`, `diag_moral`, `mesure_pc`, `prof_gestion`, `sonde_phase2`, `test_ui`.

Sans retouche, 13 tests de la série s'arrêtent sur une erreur de script : les 8 qui utilisent `ville_ref`, plus phase 2, phase 3, phase 3b, phases 4-5 et `test_audit`.

Deux tests ont en plus des contrôles qui supposent qu'une personne est un agent :
- **`test_menages`** : 8 contrôles comptent les habitants avec `count` (agents), alors que la table contient aussi les personnes sans agent (`n_pers`). Exemples : chaque habitant suivi appartient à un ménage ; logés = population ; nombre de personnes dans la sauvegarde.
- **`test_i0108`**, T-SAV-04 : il attend pour `ville_6` autant de personnes que dans le fichier (2 931). La migration en ajoute 1 072, comme le veut la décision D3 (4 003).

**Options.**
- **A (recommandée) :**
  - remplacer `g._residents` par `g._settle_demand` dans les 14 fichiers, une ligne chacun : l'intention reste de fixer la population visée. Exception : la colonne « habitants » du résumé de `mesure_pc` lit `g._pop`, la population ;
  - dans `test_menages`, compter les personnes avec `n_pers` au lieu de `count` dans ces 8 contrôles ;
  - dans T-SAV-04, vérifier que les 2 931 personnes du fichier sont toutes là et que la population vaut l'ancien `residents` à 6 près (un ménage).
  - Les retouches des 6 fichiers de la série, de `test_menages` et de `test_i0108` sont exactement celles qui ont tourné au §5. Les 8 outils ne font pas partie de la série : je les ai seulement vérifiés au chargement (pas d'erreur d'analyse).
- **B :** ne retoucher que le nom (`_settle_demand`). `test_menages` reste à 12/20 et T-SAV-04 échoue, puisqu'ils décrivent l'ancien modèle.
- **C :** ne rien retoucher. 13 tests de la série ne démarrent plus.

Le diff exact (16 fichiers, 32 lignes ajoutées) est dans `journaux_I-02-02/D-13/retouches_D-13.diff`.

## 9. Points ouverts

- **`_housing` au chargement** (§7) : le calculer avant les effets, comme `_pop`. Petit, mais cela change le premier calcul de clientèle après un chargement. À faire dans une intervention à part, si vous le souhaitez.
- **`test_phase3`, employeurs « trop pleins »** : 2 échecs sur 20 passages du nouveau code, 0 sur 9 de l'ancien, cause non trouvée (§5). Je propose de garder la version de diagnostic dans les séries suivantes : elle affichera le détail au prochain échec. Il est possible qu'I-02-02 rende ce cas plus fréquent, je ne peux pas l'exclure.
- **`test_phase45`, accident non produit** une fois sur sept (§5).
- **Plantage connu** (`propagate_notification()`, signal 11) : il bloque toujours `test_input`.
- **Statuts étudiant et inactif** avec 05_02 ; **pyramide des âges INSEE** ; **mesure sur Windows**. Inchangés.
- I-02-03 (naissances et décès) pourra créer et retirer des personnes sans agent, dans les mêmes tables.
