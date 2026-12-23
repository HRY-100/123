# I-02-04b — Chargement déterministe (lot L2, décision D-29 A)

Rédigé le 13 décembre 2026. **Audit validé le 13 déc., options A pour D-33 à D-38** (« Je valide l'audit, options A pour D-33 à D-38 »). **D-39 A retenue** (« Je prends la vitesse par défaut pour D-39 »). Réalisation au §11 à §14. **Validée le 13 déc.** (« validez I-02-04b ? pose l'étiquette I-02-04b et  lancer l'intervention D-31/D-32 (démographie en 4 tranches). »). Étiquette `I-02-04b`. Les §2 à §10 sont l'audit, tel qu'il a été présenté avant les décisions.

Le nom « I-02-04b » est provisoire : le propriétaire peut le changer.

## 1. État initial et point de restauration

- I-02-04 validée le 13 déc. avec les options A pour D-28 à D-32, étiquette `I-02-04` (commit 1b5bb7c).
- Lancement : « vasy, lance l'audit du chargement déterministe ».
- Point de restauration : `avant-I-02-04b`, sur le commit 1b5bb7c.

## 2. Ce qu'on cherche

Le défaut a été vu pendant I-02-04 (D-29) :
- on charge deux fois le même fichier dans la même partie ;
- les deux suites divergent après quelques jours ;
- le défaut existait déjà à l'étiquette I-02-03.

Le but : **le résultat d'un chargement ne dépend que du fichier**. Il ne doit pas dépendre de ce qu'on a joué avant dans la même session.

## 3. Méthode

Deux sondes, rangées dans `journaux_I-02-04b/audit/`.

**`sonde_pause.gd`** travaille arbre en pause, comme T-INT-09 : pas d'image, donc pas de trafic en temps réel. Elle compare l'état complet de la sauvegarde (sans date ni caméra) jour après jour. Elle a quatre modes :
- **`fabrique`** : construit une ville, joue 8 jours et sauve l'emplacement 4.
- **`double`** : charge l'emplacement 4 et joue 5 jours, puis recommence dans le même processus. Elle compare aussi les variables en mémoire de 13 modules.
- **`autre`** : joue d'abord une autre ville sur une autre carte, puis charge l'emplacement 4 et joue 5 jours.
- **`continu`** : charge, joue 2 jours, sauve l'emplacement 5 et joue encore 3 jours. Elle recharge ensuite l'emplacement 5 et rejoue ces 3 jours.

**`sonde_fuite.gd`** travaille arbre actif, avec images et trafic. Elle compare les variables en mémoire après deux chargements.

`comparer_pause.py` donne les écarts chemin par chemin dans le fichier de sauvegarde.

## 4. Mesures (code actuel, sans correction)

**Deux processus neufs** qui chargent le même fichier donnent un état identique pendant les 5 jours. C'est ce que vérifie T-INT-09, et ça reste vrai.

**Second chargement dans le même processus :**
- l'état sauvegardé est identique au jour 0 et au jour 1 ;
- au jour +2, il y a 1 340 écarts sur 36 chemins : usure `hp`, activité et trésorerie des entreprises (`ea`, `ec`), ménages, personnes, impôts, argent ;
- au jour +5, il y en a 1 640.

**Chargement après une autre ville :** le même schéma, avec 1 352 écarts au jour +2.

**En mémoire, juste après le second chargement :** 31 variables diffèrent déjà, avant tout jour joué. Les principales :
- les grilles de couverture des services (`_cov`), de délinquance et de valeur foncière ;
- la clientèle et la charge des services, les malades par bâtiment ;
- les agrégats de l'économie et les compteurs des secours ;
- le trafic.

## 5. Causes trouvées

**1. Statistiques calculées après les effets.**
- Au chargement, `_compute_effects()` passe avant `_compute_stats()`.
- Les effets lisent donc des valeurs de la partie précédente : `_housing` (capacité des logements), qui sert à la charge des services ; `_unemployment` et `_sick_avg`, qui servent au chômage de repli des quartiers sans habitants.
- La couverture, la délinquance et la valeur foncière en dépendent, et ensuite l'usure, l'activité des entreprises, les impôts et les ménages.
- C'est la cause principale.

**2. Interpellations récentes (`_q_relief`).**
- Cette baisse temporaire de délinquance par quartier n'est ni sauvegardée ni remise à zéro au chargement.
- Avec le trafic et les secours en marche, la ville chargée hérite des interpellations de la partie précédente.
- En pause, elle reste à 0 et ne joue pas.

**3. Jour de l'horloge non relu.**
- Le chargement met `_last_day` à −1. L'horloge repart du jour courant à la première image.
- Un outil qui enchaîne `run_days` juste après un chargement perd donc un jour sans le savoir.
- T-INT-09 joue ainsi 29 jours, et non 30 : l'historique de Gestion a 29 entrées pour 30 jours.
- En jeu, le même saut peut arriver si la première image après chargement passe minuit. C'est rare.
- La sauvegarde contient pourtant le jour (`clock.day`).

**4. Restes sans effet mesuré en pause, mais réels arbre actif.**
- `_citizens._day_work_due` n'est pas remis à zéro. Après un chargement, la première image peut donc refaire tout de suite la répartition des emplois, selon la partie précédente.
- `_dispatch._next` (compteur d'identifiants d'incident) continue d'une partie à l'autre. Ces identifiants ne sont pas sauvegardés.
- `_hour` (heure du jour) garde la valeur de la partie précédente jusqu'à la première image. On le voit dans l'heure d'une ligne du journal des missions.

**5. Agrégats de l'économie** (effectifs, chiffre d'affaires, nombre d'entreprises).
- Ils gardent la valeur de la partie précédente jusqu'au premier jour d'économie.
- Seule la page Gestion les lit. Il n'y a aucun effet sur la simulation.

**6. Trafic en temps réel.**
- Le trafic avance dans un fil séparé, au rythme des images.
- Sa vitesse moyenne (`stat_avg_speed`) sert aux durées de trajet.
- Une partie jouée avec des images n'est donc pas reproductible. C'était déjà mesuré en I-01-07 : « avec 5 images par jour : différents (attendu) ».
- Le chargement relance bien le réseau du trafic (`_sync_traffic(true)`). Cette limite est hors du sujet ici.

## 6. Essais dans une copie du projet

**E1 — statistiques avant les effets.** On appelle `_compute_stats()` avant `_compute_effects()` dans `_load`, puis encore après, comme aujourd'hui.
- Second chargement dans le même processus : 0 écart sur 5 jours.
- Processus neuf : 0 écart.
- Après une autre ville : 34 écarts au jour +2 et 54 au jour +3 (usure, délinquance moyenne, impôts).
- Ce n'est pas suffisant : `_sick_avg` et `_unemployment` viennent encore de la ville d'avant.

**E2 — E1, plus remise à zéro de `_sick_avg`, `_unemployment` et `_q_relief` avant le calcul.** Le changement fait 5 lignes (`essai_E2.diff`).
- Second chargement dans le même processus : 0 écart sur 5 jours.
- Processus neuf : 0 écart.
- Après une autre ville : 0 écart sur 5 jours, sauf 2 écarts au jour +5. C'est l'heure d'une ligne du journal des missions (« 12 h » contre « 08 h »), c'est-à-dire `_hour` (cause 4).

**« Continuer » contre « recharger » (mode `continu`).**
- Sans correction : 1 436 écarts dès le jour +1.
- Avec E1 : 462 écarts au jour +1.
- Ce n'est pas atteignable aujourd'hui, avec ou sans correction. En pause, la partie continue ne recalcule jamais les effets, car ils avancent à chaque image et non dans les étapes du jour. Le chargement, lui, les recalcule.
- Ce n'est pas un défaut du chargement. C'est l'architecture : effets et trafic au rythme des images.

## 7. Décisions à prendre

**D-33 — Correction du chargement**

| Option | Contenu | Effet mesuré |
|---|---|---|
| **A (recommandée)** | E2 : remise à zéro de `_sick_avg`, `_unemployment` et `_q_relief`, puis statistiques, effets, statistiques | Chargement identique dans les 3 cas mesurés |
| B | E1 seul | Reste faux après une autre ville |
| C | Aucune correction ; défaut documenté | — |

**D-34 — Interpellations récentes (`_q_relief`)**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Remise à zéro au chargement (déjà dans E2). La baisse de délinquance des interpellations est perdue au rechargement. Elle s'efface de 15 % par jour, au plus 0,15 par quartier |
| B | Sauvegarde dans une clé facultative (format 11 inchangé ; anciens fichiers : zéro). Plus fidèle, mais touche la sauvegarde |

**D-35 — Jour de l'horloge au chargement**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Relire `clock.day` pour caler l'horloge au chargement. Plus de jour sauté, ni dans les outils, ni à la première image en jeu. T-INT-09 jouera 30 jours au lieu de 29 |
| B | Jeu inchangé ; les outils de test appellent l'horloge une fois après chaque chargement |

**D-36 — Petits restes de la partie précédente**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Remettre à zéro `_day_work_due` (dans `citizens.reset`) et `_next` (dans `dispatch.reset`), et recalculer `_hour` au chargement. Agrégats de l'économie laissés tels quels (affichage seulement, cause 5) |
| B | Ne rien changer |

**D-37 — Test de l'intervention**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Nouveau test `test_i0204b`, arbre en pause, comme T-INT-09. Il vérifie : deux chargements dans le même processus identiques sur 5 jours ; un chargement après une autre ville identique au premier ; aucun jour sauté après un chargement. T-INT-09 reste tel quel. Le trafic en temps réel n'est pas testé (cause 6) |
| B | A, plus un contrôle « continuer = recharger ». Il échouerait par construction (§6) |

**D-38 — « Continuer » et « recharger » ne donnent pas la même suite**

| Option | Contenu |
|---|---|
| **A (recommandée)** | Constat inscrit pour le lot L6 (mobilité). Faire avancer les effets et le trafic dans les étapes du jour est un chantier à part entière |
| B | Le traiter maintenant. Intervention bien plus grosse que celle-ci |

## 8. Tests proposés (à faire après validation)

- `test_i0204b` selon D-37.
- La série complète. **Conséquence attendue** : les valeurs calculées au chargement changent un peu, puisque les statistiques passent avant les effets. Un test qui compare des chiffres exacts juste après un chargement peut donc bouger. Si c'est le cas, je ne modifie aucun test existant sans accord : je présente des options.
- T-INT-09 : deux processus, résultat attendu identique.
- Contre-épreuve : correction retirée, `test_i0204b` doit échouer.
- Contrôle du code : `controle_code.py`.

## 9. Mesures exécutées pendant l'audit

Aucun test du projet n'a été lancé : le code n'a pas changé. Toutes les sondes ont tourné une par une. Journaux dans `journaux_I-02-04b/audit/` :
- `pause_fab.log` : ville fabriquée.
- `pause_a.log`, `pause_b.log`, `pause_c.log` : sans correction, en mode `double`. Comparaisons dans `comparaison_sans_correction_a_b.txt`.
- `pause_x0.log` : sans correction, en mode `autre`. Comparaison dans `comparaison_sans_correction_autre_ville.txt`.
- `pause_k0.log` : mode `continu` sans caler l'horloge ; c'est ce qui a révélé le jour sauté. `pause_k1.log` : même mode avec l'horloge calée. Comparaison dans `comparaison_continuer_recharger_sans_correction.txt`.
- `pause_e1.log`, `pause_e1b.log`, `pause_x1.log`, `pause_k1e1.log` : essai E1. Comparaisons dans `comparaison_E1*.txt` et `comparaison_continuer_recharger_E1.txt`.
- `pause_e2.log`, `pause_x2.log` : essai E2. Comparaisons dans `comparaison_E2*.txt`.
- `fuite1.log`, `fuite2.log` : arbre actif (`sonde_fuite.gd`).
- `essai_E2.diff` : le changement essayé dans la copie.

## 10. Points ouverts

- Seulement deux villes mesurées : celle de la sonde, et une autre ville pour le mode `autre`. Le test proposé reprend ce cas.
- Les agrégats de l'économie affichés dans Gestion restent ceux de la partie précédente jusqu'au premier jour (cause 5). Rien n'est proposé.
- Après validation, ordre prévu : cette intervention, puis D-31/D-32 (démographie en 4 tranches), puis I-02-05.

## 11. Réalisation

**Décisions.**
- Audit validé le 13 déc. avec les options A pour D-33 à D-38.
- D-39 A retenue le 13 déc. (« Je prends la vitesse par défaut pour D-39 »).

**Commits.** 15c0cca (D-33 à D-37), puis celui de ce rapport (D-39, tests, documents).

**Modifications du jeu** (6 fichiers, 38 lignes ajoutées, 4 retirées) :
- **`game_scene.gd`, `_load`** :
  - D-33 A et D-34 A : `_sick_avg`, `_unemployment` et `_q_relief` remis à zéro ; puis statistiques, effets, statistiques.
  - D-39 A : `_fx_loading` vaut vrai le temps des effets du chargement.
  - D-35 A : appel de `_clock.cale(_day_index())`. Ce jour est celui que la sauvegarde écrit dans `clock.day` ; il est recalculé depuis `time`, au cas où le fichier aurait été modifié à la main.
  - D-36 A : appel de `_update_hour()`.
- **`sim_clock.gd`** (D-35 A) : nouvelle fonction `cale(day)`. Elle vide la file et fixe le jour en file et `_last_day` ; le jour suivant sera le premier traité.
- **`city_life.gd`** :
  - D-36 A : l'heure du jour passe dans `_update_hour()`, appelée à chaque image comme avant.
  - D-39 A : `_compute_commutes` prend la vitesse par défaut (10 m/s) quand `_fx_loading` est vrai.
- **`city_data.gd`** : nouvelle variable `_fx_loading`.
- **`citizens.gd`, `reset`** (D-36 A) : `_day_work_due` remis à faux.
- **`dispatch.gd`, `reset`** (D-36 A) : `_next` remis à 1.
- Format de sauvegarde inchangé (11). Aucune règle du contrôle du code ajoutée.

**Nouveau test `test_i0204b`** (D-37 A) : 8 contrôles, arbre en pause, emplacement 5 nettoyé à la fin.
- Ville de référence sauvée.
- D-35 : horloge calée sur `clock.day`, rien en attente.
- D-35 : aucun jour sauté au premier `run_days` (jour suivant traité, Gestion gagne 1 relevé).
- D-34 : interpellations à 0 après le chargement A.
- Chargement B, après des restes faussés exprès (interpellations 0,1, heure 3 h, compteur 9999, emplois en attente) : les restes reviennent aux valeurs du chargement A.
- Chargement B : états identiques au chargement A sur 6 relevés (jours 0 à +5).
- Chargement C, après une autre ville jouée sur une autre carte : restes comme au chargement A.
- Chargement C : états identiques au chargement A sur 6 relevés.

**Constat pendant la réalisation (D-39).**
- Au premier passage, le chargement C différait sur le « trajet moyen » de Gestion.
- Pendant les effets du chargement, `_compute_commutes` lisait la vitesse du trafic de la ville d'avant : le nouveau réseau n'est appliqué qu'à l'image suivante.
- L'audit disait « le chargement relance bien le réseau du trafic » (§5, cause 6). C'est vrai, mais seulement à partir de l'image suivante, trop tard pour les calculs du chargement lui-même.
- Option A retenue : vitesse par défaut pendant ces effets. En jeu, les calculs suivants reprennent la vitesse du nouveau trafic.

## 12. Tests exécutés

Tous un à la fois, sur la machine de travail (4 cœurs, sans carte graphique, Godot 4.7.2).

**`test_i0204b`, mise au point** (`mise_au_point/`) :
- passage 1, avant D-39 : 7/8 ;
- diagnostic : indicateur « Trajet moyen », 5,27 contre 5,21 ;
- option D-39 A essayée dans une copie : 8/8.

**`test_i0204b` dans le projet, avec D-39 A : 8/8 sur 4 passages.** Ce sont le passage 2 (`validation/`), les passages 3 et 4 (`validation/`), et celui de la série. La ville de référence varie d'un passage à l'autre : 1 365 à 1 401 bâtiments.

**Contre-épreuve** (`contre_epreuve/`) : dans une copie, un défaut remis à la fois. Les 4 défauts sont repérés.
- Défaut 1, chargement sans remise à zéro ni statistiques avant les effets : 5 échecs. Les interpellations de la ville fabriquée restent à 0,05 après le chargement ; les états B et C diffèrent dès le jour +1.
- Défaut 2, horloge non calée : 2 échecs (`_last_day` −1 ; Gestion 9 → 9 relevés, jour sauté).
- Défaut 3, restes non remis : 4 échecs (heure 12,7 contre 15,9 ; compteur d'incidents 10 040 ; emplois en attente ; écart au jour +5 dans le journal des missions).
- Défaut 4, vitesse du trafic lue pendant le chargement : 1 échec (chargement C, Gestion, dès le jour +1).

**Série complète dans le projet** (`serie/`, 26 tests puis partie 2). Elle est identique à la série d'I-02-04 :
- tout vert, sauf `test_i0203` 37/40, avec ses échecs connus : T-DEM-13 18,6 ms (D-31) ; T-DEM-09 sur 72 jours, natalité 5,5 ‰ et mortalité 13,2 ‰ (D-30) ;
- `test_i0204` 30/30 ; `test_i0204b` 8/8 ;
- aucune erreur de script ;
- aucun test existant modifié ;
- `test_audit` : `_end_of_day` 24,4 ms (22,2 ms à la série d'I-02-04). Le jour lui-même n'est pas touché ; l'écart est dans la variation habituelle de la machine.

**T-INT-09** (deux processus) : IDENTIQUES. La partie joue maintenant 30 jours : 30 relevés dans Gestion, contre 29 avant (D-35).

**Fenêtre, saisie, contrôle du code :**
- `test_i0111_fenetre` : 9/9 sans affichage, 7/7 sous écran virtuel ;
- `test_input` : 38/38 ;
- contrôle du code : 13 règles actives, 0 échec.

## 13. Critères d'acceptation

- Le résultat d'un chargement ne dépend que du fichier, arbre en pause. Le second chargement dans le même processus et le chargement après une autre ville donnent les mêmes états que le premier chargement, sur 6 relevés, à chacun des 4 passages : **atteint**.
- Plus de jour sauté après un chargement : **atteint**. T-INT-09 joue 30 jours.
- Anciennes sauvegardes : format inchangé ; `test_compat`, `test_i0108` et `test_etat` sont verts.
- Hors du critère, comme décidé :
  - le trafic en temps réel (D-37 A) ;
  - « continuer » et « recharger », constat pour le lot L6 (D-38 A) ;
  - les agrégats de l'économie affichés dans Gestion, qui restent ceux de la partie d'avant jusqu'au premier jour d'économie (§5, cause 5).

## 14. Points ouverts

- **D-38 A** : constat inscrit pour le lot L6. Les effets et le trafic avancent à chaque image, pas dans les étapes du jour, donc « continuer » et « recharger » ne donnent pas la même suite.
- En jeu, pendant les premières images après un chargement, la vitesse moyenne des habitants (`_speed`, qui sert à la répartition des emplois) lit encore le trafic de la ville d'avant, jusqu'au premier calcul du trafic sur le nouveau réseau. C'est l'option B de D-39, non retenue ; le mode avec images n'est pas reproductible de toute façon (I-01-07).
- Suite prévue : l'intervention D-31/D-32 (démographie en 4 tranches), puis I-02-05, dernière intervention du lot L2.

## 15. Validation

I-02-04b validée le 13 déc. par le propriétaire (« validez I-02-04b ? pose l'étiquette I-02-04b et  lancer l'intervention D-31/D-32 (démographie en 4 tranches). »). Étiquette `I-02-04b`. Suite : l'intervention D-31/D-32 (démographie en 4 tranches), lancée à la même demande.
