# CITÉ — Audit technique (Phase 0)

4 décembre 2026 · version du projet livrée le 4 décembre 2026 (CITE-complet, refonte UI 1re passe)

**Révision 2 (4 décembre 2026) : la cible passe d'Android à Windows** (décision du propriétaire). Android est abandonné ; contrôles souris et clavier ; développement sur PC Windows. Les sections touchées sont la synthèse, C, D, E et F, plus la nouvelle section **D2**. Les mesures de l'audit, faites sur PC, restent valables.
**Révision 11 (5 décembre 2026) : graphismes plus réalistes, lot 2 « nature et détails »** (nouvelle section **D11**).

**Révision 10 (5 décembre 2026) : graphismes plus réalistes, lot 1 « ville »** (nouvelle section **D10**).

**Révision 9 (5 décembre 2026) : sol Terrain3D à la place de HTerrain** (nouvelle section **D9**).

**Révision 8 (5 décembre 2026) : phases 4 et 5 livrées, social et secours** (nouvelle section **D8**) :
- éclairage public (électricité + budget) et délinquance par quartier ;
- secours : incidents, véhicules envoyés par la route, résultat selon le délai (`dispatch.gd`) ;
- déchets et eaux usées en réseaux avec capacité, bennes visibles ;
- la sauvegarde version 10.

**Révision 7 (5 décembre 2026) : phase 3b livrée, fin de la mobilité** (nouvelle section **D7**) :
- sens uniques sur les rues et ronds-points sur les carrefours, deux nouveaux outils de route ;
- 2 voies par sens sur les avenues et autoroutes, avec dépassements ;
- des bus qui prennent de vrais voyageurs ;
- deux-roues et taxis ;
- véhicules de secours visibles, auxquels les voitures cèdent le passage ;
- la sauvegarde version 9.

**Révision 6 (5 décembre 2026) : phase 3a livrée, mobilité** (nouvelle section **D6**) :
- un employeur ou une école pour chaque habitant suivi, et des sorties vers un commerce ou un lieu de loisirs ;
- des voitures qui vont d'un point A à un point B, avec feux, stops et priorité à droite ;
- un stationnement compté et un nouveau bâtiment, le Parking public ;
- des piétons qui marchent vers leur destination ;
- la sauvegarde version 8.

**Révision 5 (4 décembre 2026) : phase 2 livrée, logement et économie** (nouvelle section **D5**) :
- une entreprise dans chaque bâtiment d'emploi ;
- des loyers par quartier et par génération, et le taux d'effort ;
- logement social, logements libres et déménagements ;
- passage d'une génération à la suivante en re-zonant ;
- bus d'événements branché sur le journal ;
- sauvegarde version 7.

**Révision 4 (4 décembre 2026) : décisions du propriétaire appliquées, phase 1 livrée** (nouvelle section **D4**) :
- réglage du moral A + B ;
- ménages et revenus ;
- population mixte : 10 000 habitants suivis un par un, le reste en groupes ;
- sauvegarde version 6.

Première mesure sur le PC de référence : stable dans la durée, mais 28 img/s. La carte graphique limite.

**Révision 3 (4 décembre 2026) : F0 validée par le propriétaire, stabilisation de phase 0 faite** (nouvelle section **D3**) :
- diagnostic du moral, avec des options chiffrées ; le choix est laissé au propriétaire ;
- Gestion mis à jour sans reconstruire ses éléments ;
- ancien code retiré ;
- registre des données (`docs/REGISTRE_DONNEES.md`).

Aucun réglage de jeu ni format de sauvegarde n'est changé.

Version en ligne, modifiable : https://claude.ai/artifact/LGz8RAXHH9aEt9XFEbTB1i

## Synthèse

CITÉ possède déjà une base saine pour devenir systémique : 25 000 habitants individuels, un trafic sur thread séparé et un tableau de bord branché sur les vraies données. Le chantier principal n'est donc pas d'ajouter des systèmes, mais de **relier** l'existant autour de deux objets absents : le **ménage** et l'**entreprise**.

**Faits établis (lecture du code) :**

- 26 scripts GDScript, 16 606 lignes, 5 scènes ; chaîne d'héritage de 6 niveaux qui porte toute la ville.
- Habitants individuels (citizens.gd) : âge, logement, emploi oui/non, mode de transport, agenda travail-loisirs. Ni revenu, ni ménage, ni qualification.
- Pas d'entreprises : les emplois sont une capacité par bâtiment, sans salaires, recrutements ni faillites.
- Pas de loyers, de saisons, de déchets, d'eaux usées, d'élections ni d'ambulances.
- Les secours ne se déplacent pas : un incendie s'éteint si la couverture pompiers dépasse 35 %.
- La sauvegarde (version 5) n'enregistre pas les habitants : ils sont recréés au chargement.
- Aucun système d'événements : les modules s'appellent directement.

**Non vérifié :** 60 images/s sur la machine de référence (i5-9300H, GTX 1050 Ti), endurance 30 minutes, mémoire, rendu sous Windows. Le jeu n'a encore jamais été lancé sous Windows.

**Bloquant pour Windows (constaté dans le code, section D2) :** la caméra et les outils ne répondaient qu'au toucher. **Levé par la livraison F0.** Les contrôles souris et clavier sont codés et passent les 38 essais automatiques. Le propriétaire a validé la livraison sur son PC, sans fournir le détail des tests ni les mesures.

**Recommandation (PROPOSED) :** livrer d'abord un portage Windows (contrôles souris et clavier, interface et réglages de PC, export Windows), puis stabiliser et mesurer sur le PC de référence (phase 0), et enfin livrer un premier incrément « Ménages et revenus » greffé sur citizens.gd, sans toucher au trafic (section F).

**Décisions attendues du propriétaire :**

1. Valider l'ordre des phases suivantes (section D4 : allègement du rendu proposé avant la phase 2).
2. Refaire la mesure avec cette version (section D4) : le rapport indique désormais la carte graphique utilisée, l'écran et la résolution. Lancer aussi « Mesurer les performances », qui chiffre le coût de chaque partie du rendu.

**Décisions déjà prises :** réglage du moral A + B ; sauvegarde version 6 autorisée ; 25 000 habitants « individuels + groupes » (4 décembre 2026) ; cible Windows seule (Android abandonné), contrôles souris et clavier, développement sur PC Windows ; schéma de contrôles validé ; livraison F0 essayée et validée sur le PC du propriétaire ; configuration du PC de référence (section D2) ; générations des bâtiments (voir plus bas).

## A. État des lieux

La ville est une seule grande scène (game_scene.tscn) dont le script hérite de cinq couches ; tous les autres systèmes sont des nœuds enfants qui lisent et écrivent directement dans cette scène. Grille de 64 × 64 cases (768 m), journée de jeu de 120 s.

**Cœur de la ville (chaîne d'héritage)**

| Script | Lignes | Rôle |
| --- | --- | --- |
| bench_scene.gd | 860 | Caméra, lumière, rendu de base |
| city_data.gd | 1 165 | Constantes, toutes les variables partagées, charte UI, notifications |
| city_terrain.gd | 765 | Relief, carte, types de cartes |
| city_build.gd | 1 845 | Routes, zonage, construction, densités, services, chantiers |
| city_life.gd | 1 311 | Statistiques, effets (couverture, pollution, valeur foncière), mois, événements, précarité |
| game_scene.gd | 1 362 | Interface de jeu, outils, sauvegarde, boucle principale |

**Modules enfants**

| Script | Lignes | Rôle |
| --- | --- | --- |
| building_kit.gd | 1 483 | Géométrie procédurale des bâtiments |
| game_ui.gd | 1 280 | Menus, pause, sauvegardes, paramètres, fiche bâtiment, confirmations |
| gestion.gd | 1 164 | Tableau de bord (7 onglets, Pourquoi, alertes, leviers, historique 360 jours) |
| missions.gd | 925 | Demandes, dilemmes, journal, quartiers nommés |
| city_sim.gd | 647 | Trafic sur thread séparé, un MultiMesh, feux et lignes d'arrêt |
| diagnostics.gd | 461 | Mesures, sonde de performance |
| fleet.gd | 366 | Bus (lignes du joueur) et camions de livraison |
| citizens.gd | 330 | Habitants individuels, agenda, emploi, mode de transport |
| tutorial.gd, ui_fx.gd, loading.gd, peds.gd, flanerie.gd, weather.gd | 95–292 | Tutoriel, animations UI, chargement, piétons, Flânerie, météo |
| sim_benchmark, benchmark_runner, perf_logger, quality_settings, combined_scene | 131–458 | Outils de mesure et réglages qualité |

**Fonctionnel (vérifié par les tests automatiques sur PC)**

- Construction : routes (3 types), 5 zones × 3 densités, 3 variantes visuelles, chantiers animés, grues.
- Services : 3 niveaux avec agrandissement d'emprise, capacité, saturation, budget par service.
- Habitants individuels jusqu'à 25 000 : logement, emploi, trajets, loisirs le week-end, mode de transport.
- Trafic : véhicules sur thread, files, freinage, feux ; bus à arrêts ; camions de livraison.
- Économie publique : impôts par zone, entretien, emprunts, faillite après 6 mois de déficit.
- Social : chômage local, expulsions, sans-abri, campements, foyers, soupes populaires.
- Pilotage : missions, dilemmes, journal, tableau de bord avec « Pourquoi ? » et leviers, sauvegarde version 5.

**Partiel**

- Délinquance, santé, éducation : cartes de couverture et moyennes, sans parcours individuels.
- Incendies : propagation et extinction selon la couverture, sans véhicule ni délai d'intervention.
- Commerces : clientèle calculée, sans types de commerces ni fermetures réelles.
- Électricité et eau : capacité globale reliée par la route, sans réseau, pression ni pannes locales.
- Piétons : nombre lié à la population, marche aléatoire sans destination.
- Code de la route : feux et files, sans priorité à droite, stops, clignotants, stationnement.
- Météo : états visuels, sans effet sur la simulation.

**Absent**

Ménages, revenus, loyers, marché immobilier, qualifications, entreprises, parcours professionnels, ambulances et dispatch des secours, déchets, eaux usées, saisons, catastrophes, élections, pétitions, associations, conjoncture extérieure, comparaison avant/après une décision, système d'événements.

## B. Dépendances

Toutes les données vivent dans une seule scène et chaque module y accède directement par `game._xxx` : c'est simple et rapide, mais personne n'est « propriétaire » d'une donnée, et ajouter les ménages sans règle multiplierait les écritures croisées.

**Données partagées principales (toutes dans city_data.gd)**

- Par case (tableaux 64 × 64) : routes, zones, densité, lots, couverture des 6 services, pollution, bruit, criminalité, valeur foncière.
- Par bâtiment (dictionnaire `_bld`) : type, emprise, étages, densité, satisfaction, électricité, eau, chantier, incendie, abandon.
- Ville : argent, impôts, budgets, emprunts, habitants, logements, emplois, chômage, sans-abri, moral moyen.
- Habitants (citizens.gd, tableaux compacts) : logement, âge, emploi, mode, état, horaires.

**Doublons et incohérences repérés**

| Sujet | Constat | Risque |
| --- | --- | --- |
| Habitants d'un bâtiment | citizens.gd compte les agents logés ; la fiche bâtiment et une partie des effets utilisent une formule étages × cases × 6 × taux d'occupation | Deux chiffres différents pour le même immeuble |
| Chômage | Calculé depuis les agents, avec un repli sur une estimation globale | Valeurs qui sautent quand le repli s'active |
| Panneau Budget | L'ancien panneau (`_budget_panel`) existe encore à côté de l'onglet Budget de Gestion | Deux écrans pour les mêmes impôts |
| Vues | `_cycle_view` (ancien cyclage) coexiste avec le menu déroulant | Code mort à retirer ou à rebrancher |
| Piétons | peds.gd marche au hasard ; citizens.gd sait qui est dehors à pied | Les piétons visibles ne correspondent à aucun trajet |
| Voitures | city_sim.gd a sa propre flotte, mise à l'échelle par le nombre d'agents en voiture | Pas d'origine ni de destination par véhicule |
| Moral | Satisfaction par bâtiment + humeur des dilemmes + facteurs du Pourquoi | Moral à 0–17 % observé en test, cause non identifiée |

**Risques de couplage**

- La chaîne d'héritage met 7 400 lignes dans un seul objet ; un nom de variable en double casse tout (déjà arrivé avec `_box`).
- L'ordre des calculs est implicite : effets en 8 étapes (une par image), statistiques, fin de jour, fin de mois. Un nouveau système peut lire une donnée à moitié recalculée.
- Le thread du trafic lit les routes : toute modification du réseau doit passer par la synchronisation existante (`_sync_traffic`).

**Manques architecturaux**

1. Aucun bus d'événements (0 signal dans le jeu) : le journal, les missions et le tableau de bord interrogent tout eux-mêmes.
2. Aucun registre des données : source, propriétaire, fréquence et sauvegarde ne sont documentés nulle part.
3. Aucune entité ménage ni entreprise : impossible de calculer un taux d'effort ou une faillite.
4. Aucun ordonnanceur multi-fréquence explicite : les cadences sont réparties à la main dans `_process`, `_end_of_day` et `_end_of_month`.

## C. Performances

Sur PC, la simulation tient largement dans le budget d'une image de 16,7 ms (60 images/s) ; le seul pic mesuré est le rafraîchissement du tableau de bord Gestion (46 ms toutes les 2 s). Ils viennent d'un PC de test modeste (2 cœurs à 2,3 GHz) et d'un rendu de compatibilité ; ils donnent un ordre de grandeur pour la simulation, pas pour le rendu. La mesure qui fait foi est celle du PC de référence.

**Mesure du 4 décembre 2026** (PC de test, Xeon 2,3 GHz, 2 cœurs, ville automatique de 1 394 bâtiments, 8 534 habitants simulés, 9 771 emplois ; script outils/tests/test_audit.gd) :

| Calcul | Cadence | Coût mesuré |
| --- | --- | --- |
| Habitants (1/8 des agents par image) | chaque image | 0,54 ms |
| Effets (couverture, réseaux, foncier, trajets, moral, lumières) | 1 étape par image, cycle d'1 s | 1,7 à 3,0 ms par étape |
| Statistiques générales | régulière | 1,6 ms |
| Fin de jour | toutes les 120 s | 2,4 ms |
| Fin de mois | mensuelle | 3,9 ms |
| Rafraîchissement Gestion (reconstruit tous les nœuds) | toutes les 2 s, panneau ouvert | **45,9 ms** |
| Trafic | thread séparé | hors image principale |

Mémoire statique : 116 Mo ; 2 597 nœuds dans la scène. Plafonds d'affichage : 2 000 piétons, 40 bus, 30 camions, véhicules du trafic en un seul MultiMesh.

**Principaux coûts (constat)**

- CPU : les effets par case (64 × 64 × 6 services) et la boucle des habitants en GDScript.
- Interface : la reconstruction complète des nœuds de Gestion. Correctif simple : mettre à jour les textes au lieu de recréer les cartes.
- Rendu (non mesuré ici) : nombre d'appels de dessin des bâtiments et des ombres, déjà suivi par diagnostics.gd.

**Risques liés aux 25 000 habitants (estimation)**

- Sur cette carte, 9 576 logements plafonnent à environ 8 500 habitants : 25 000 demandent environ trois fois plus de logements, donc des densités « Nouvelle génération » étendues.
- Habitants : coût linéaire, soit environ 1,6 ms par image à 25 000 sur le PC de test. Un PC de bureau récent devrait faire mieux (hypothèse à vérifier sur la machine de référence) : acceptable seul.
- Ajouter revenus, ménages et décisions de logement à chaque agent et à chaque image dépasserait ce budget. Les décisions lentes (logement, déménagement) doivent tourner par lots, une fois par jour ou par mois, et agrégées par ménage et par quartier.
- Un trajet par véhicule avec origine et destination exige un cache d'itinéraires ; sans lui, le calcul de chemins est le premier risque de chute sous 60 images/s.

**Capacité à atteindre 60 images/s :** plausible pour la simulation actuelle d'après ces mesures, et plus facile sur PC que sur téléphone (pas de limitation thermique comparable), mais non démontrée sur la machine de référence. Le rendu en haute résolution (2560 × 1440 ou 4K) est la principale inconnue. GDExtension n'est pas justifié aujourd'hui : aucune fonction mesurée ne dépasse 3 ms.

## D. Compatibilité

La base est compatible avec une évolution progressive : la sauvegarde accepte déjà les champs manquants et l'interface lit les vraies données. Le point faible est la reprise des habitants au chargement.

| Domaine | État actuel | Point d'attention pour la suite |
| --- | --- | --- |
| Sauvegardes | JSON version 5, 3 emplacements + aperçu ; chaque champ est lu avec une valeur par défaut, donc les anciennes parties se chargent | Le numéro de version n'est jamais relu ; les habitants, ménages futurs et entreprises ne sont pas enregistrés. Une version 6 doit les ajouter et savoir les reconstruire depuis une version 5 |
| Windows | Jeu conçu pour Android ; portage F0 (souris et clavier, affichage, export) codé et testé sous Linux (détail en section D2) | Jamais lancé sous Windows : validation sur le PC de référence en attente |
| Godot | Version de l'éditeur Windows à confirmer (4.7.2 sur le téléphone jusqu'ici) ; tests automatiques faits avec Godot 4.5.1 sous Linux (rendu de compatibilité) | Aligner la version des tests sur celle de l'éditeur Windows ; un écart peut masquer un avertissement ou une différence de rendu |
| Interface | Charte et animations centralisées (city_data.gd, ui_fx.gd) ; 270 boutons, tous reliés à une action | Le tableau de bord demande 6 onglets ; il en a 7 (« Bâtiments » ajouté). L'indicateur « Taux d'effort logement » n'existe pas encore : il remplacera « Électricité et eau » quand les loyers existeront |
| Ressources et scènes | Géométrie procédurale (building_kit.gd), presque aucun fichier de ressource ; 5 scènes dont 3 de mesure | hterrain_test reste hors livraison ; les scènes de mesure sont à garder pour les tests de charge |

Aucune dépendance externe n'est installée. HTerrain (décision D-05) n'est pas intégré au jeu, seulement en scène d'essai.

## D2. Passage à Windows (décision du propriétaire, 4 décembre 2026)

Décisions : **Windows seul** (Android abandonné), **souris et clavier**, **développement sur PC Windows**. Machine de référence : PC portable du propriétaire, Intel Core i5-9300H (4 cœurs, 2,4 GHz), 24 Go de mémoire, NVIDIA GeForce GTX 1050 Ti 4 Go plus Intel UHD Graphics 630 ; écran non précisé (supposé 1920 × 1080). `project.godot` d'origine perdu : projet recréé par le propriétaire, `project.godot` réécrit pour lui.

**Constats dans le code**

| Sujet | Constat | Effet sous Windows |
| --- | --- | --- |
| Contrôles de la carte | `game_scene.gd:292-356` ne lit que `InputEventScreenTouch` / `InputEventScreenDrag` ; la souris ne sert qu'à la molette | Sans émulation du toucher : ni déplacement, ni outils, ni fiche. Avec émulation : un seul « doigt », donc pas de rotation |
| Flânerie | `flanerie.gd` : le regard ne suit que le glissement du doigt (`look`) | Impossible de regarder autour à la souris |
| Écran de chargement | `loading.gd:52-56` lit déjà le clic de souris | Fonctionne |
| Clavier | Aucun raccourci, aucune action dans la carte des entrées | Rien à la touche, pas même Échap |
| Taille de l'interface | `game_ui.gd:855-859` : référence 2340 × 1080 (téléphone 19,5:9) | En 1920 × 1080, interface réduite à 82 % ; mise en page prévue pour un écran plus large |
| Survol | Aucun état de survol ni infobulle propres au jeu | Peu lisible à la souris |
| Textes | Environ 15 libellés disent « touchez », « glissez un doigt », « pincez » (tutorial.gd, loading.gd, gestion.gd, game_scene.gd, fleet.gd, diagnostics.gd) | Consignes fausses |
| Vibrations | `missions.gd:400, 757` (`Input.vibrate_handheld`), option dans les paramètres | Sans effet sous Windows, sans erreur ; l'option est inutile |
| Graphismes | MSAA 2× par défaut, 2 cascades d'ombres, sonde de reflets coupée (4 à 9 ms mesurés sur S25), réglages commentés « mobile » | Valeurs par défaut à recaler sur le PC de référence |
| Fenêtre | Aucun réglage de résolution, plein écran, synchronisation verticale ni limite d'images | À ajouter dans Paramètres |
| Moteur de rendu | Inconnu (`project.godot` absent du paquet) ; probablement « Mobile » | Forward+ possible sur PC : à décider après mesure |
| Outils | `outils/tex_pack.sh` est un script Termux (chemins `/storage/emulated/0`) ; `test_ui.gd` écrit dans `/tmp/gtest` | Ne tournent pas sous Windows |
| Sauvegardes | JSON dans `user://` | Compatibles : copier les `ville_*.json` du téléphone vers `%APPDATA%\Godot\app_userdata\<projet>\` |

**Schéma de contrôles (validé par le propriétaire le 4 décembre 2026, codé)**

| Action | Souris | Clavier |
| --- | --- | --- |
| Outil actif (route, zone, service, démolition…) | Clic gauche, glisser pour tracer | |
| Fiche d'un bâtiment (outil Caméra) | Clic gauche sans glisser | |
| Zoom vers un point | Double clic gauche | |
| Déplacer la caméra | Glisser clic droit, ou clic gauche glissé avec l'outil Caméra | ZQSD (touches physiques, donc WASD en QWERTY) et flèches |
| Pivoter la caméra | Glisser clic milieu | A / E |
| Zoomer | Molette | + / − (pavé numérique ou rangée du haut), Page préc. / Page suiv. |
| Annuler le tracé en cours | Clic droit court | Échap |
| Revenir à l'outil Caméra | Clic droit court (sans tracé en cours) | Échap |
| Fermer ce qui est ouvert, puis menu pause | | Échap (du plus récent au plus général) |
| Annuler la dernière action | | Ctrl+Z |
| Outils | | 1 à 9, 0 (Loisirs), L (Lignes) |
| Gestion, Journal, Missions, Vue suivante, Conseils | | G, J, M, V, Tab |
| Pause, vitesses ×1 à ×8 | | Espace, F1 à F4 |
| Flânerie | Bouton gauche ou droit tenu pour regarder (souris capturée) | ZQSD pour marcher, Maj pour courir, A / E pour pivoter, C pour le mode cinéma, Échap pour sortir |

Écarts avec la version proposée : clic droit court qui revient aussi à la caméra, Ctrl+Z, M, Tab, L, F4 et Maj ajoutés. Les chiffres de la rangée du haut sont lus par position physique : en AZERTY, « & é " ' ( … » fonctionnent sans Maj. Pendant un écran plein (menu, pause, paramètres, emplacements, confirmation), seul Échap agit.

Survol : avec un outil autre que Caméra, la case sous le curseur montre l'aperçu de l'outil avant le clic (emprise et validité d'un service, par exemple). Infobulles avec le raccourci sur la barre d'outils, la colonne de droite, les vitesses et Menu. Correction de l'audit : les boutons avaient déjà un état de survol dans le thème ; il manquait les infobulles et l'aperçu sur la carte.

**Contenu de la livraison F0 « Portage Windows » (VALIDÉE par le propriétaire)**

1. Contrôles ci-dessus : module « Souris et clavier » à la fin de `game_scene.gd`, et `flanerie.gd` ; code tactile conservé, non maintenu (il ignore la souris simulée par un écran tactile, et inversement). Les raccourcis sont des actions `cite_*` déclarées au démarrage si `project.godot` ne les définit pas : on peut les redéfinir dans Projet > Paramètres > Contrôles.
2. Interface : la mise en page reste dessinée pour 2340 × 1080 et s'adapte à la fenêtre (82 % en 1920 × 1080, 109 % en 2560 × 1440, 164 % en 3840 × 2160). L'ancien plafond de 100 % empêchait l'agrandissement sur les grands écrans : il passe à 300 %. Recalcul quand la fenêtre change de taille. **Écart avec la proposition** (référence 1920 × 1080 à l'échelle de la hauteur) : en 1920 × 1080 cela aurait donné un canevas plus étroit que la mise en page actuelle, avec un risque de chevauchements ; le texte de base fait 21 px en 1080p, lisible sur un écran de PC, et « Taille de l'interface » reste réglable.
3. Paramètres : nouvelle colonne « Affichage » (mode Fenêtre ou Plein écran, taille de la fenêtre 1280 × 720 / 1600 × 900 / 1920 × 1080, synchronisation verticale, limite à 30, 60 ou 120 images/s ou libre). Le mode et la taille ne s'appliquent que s'ils changent, pour ne pas défaire un redimensionnement à la souris. L'option Vibrations est retirée de l'écran (la variable reste, à faux). Valeurs graphiques par défaut inchangées (MSAA 2×, ombres douces, reflets coupés) : elles sont raisonnables pour une GTX 1050 Ti et seront recalées après la mesure.
4. Textes : 15 libellés « touchez / glissez un doigt / pincez » remplacés ; tutoriel Caméra et Routes réécrits pour la souris et le clavier.
5. Outils : `tex_pack.ps1` (PowerShell) ; `test_ui.gd` écrit dans `user://gtest` ; nouveaux tests `test_input.gd` (contrôles), `test_compat.gd` (chargement d'une ancienne sauvegarde) et `test_ui_rapide.gd` (3 captures pour vérifier une résolution).
6. Projet : `project.godot` recréé (scène principale `bench/game_scene.tscn`, rendu Forward+, fenêtre maximisée 1600 × 900 au premier lancement, émulation du toucher désactivée) ; `export_presets.cfg` avec le préréglage « Windows Desktop » (exécutable unique `export/CITE.exe`, outils et documents exclus).

**Critères d'acceptation de F0 — état au 4 décembre 2026** (tests faits ici sous Linux avec Godot 4.7.2, écran virtuel et rendu logiciel)

- [x] Contrôles : `test_input.gd` injecte de vrais événements de souris et de clavier (AZERTY simulé) dans une fenêtre de 1920 × 1080 : **38 essais sur 38 réussis** (caméra au clavier et à la souris, tracé et abandon de route, Ctrl+Z, zonage, aperçu au survol, pose d'un service, fiche, Échap en cascade, vitesses, pause, Gestion, journal, vues, blocage pendant la pause, Flânerie).
- [~] Captures : les 19 captures en 1920 × 1080 ne montrent ni texte coupé ni chevauchement ; le contrôle trouve 279 boutons, dont 3 « sans action » (Avancer, Courir, Reculer de la Flânerie, reliés par appui et relâchement et non par clic : ce n'est pas une régression). **2560 × 1440 non capturé** : le processus est arrêté par l'environnement de test à cette taille. Sur tout écran 16:9, la mise en page est identique et seulement agrandie, la capture 1080p vaut donc pour le 1440p et le 4K, mais la netteté reste à voir sur l'écran réel.
- [~] Sauvegardes : une partie enregistrée par le code d'avant le portage (version 5, 40 bâtiments) se recharge à l'identique avec le code porté (`test_compat.gd`). **`test_run.gd` complet non terminé ici** : l'environnement a arrêté le processus ; les étapes atteintes sont identiques à la référence. À relancer sur le PC.
- [x] Aucun libellé ne parle encore de toucher, de doigt ou de pincement (recherche dans tout le code).
- [x] Essai sur le PC de référence : livraison validée par le propriétaire (« ça c'est ok »). Pas de détail reçu sur l'export, `test_run.gd` ni la carte graphique utilisée.
- [ ] Mesure de performance sur la GTX 1050 Ti (`endurance.csv`) et résolution de l'écran : pas encore fournies.

## D3. Stabilisation de phase 0 (faite le 4 décembre 2026)

Rien n'est changé dans les réglages du jeu ni dans le format de sauvegarde. Tests repassés après les changements, ici sous Linux :
- `test_input.gd` : 38 essais sur 38 ;
- `test_ui.gd` : 19 captures en 1920 × 1080 sans défaut ;
- `test_compat.gd` : l'emplacement 3 se recharge à l'identique (40 bâtiments, 112 routes).

### Moral bloqué à 0–17 % : diagnostic (lecture du code et mesure)

Outil : `outils/tests/diag_moral.gd`. Il détaille la formule de satisfaction des logements (`city_life.gd` `_fx_sat`), terme par terme, sur la ville du test automatique : 775 logements, environ 4 250 habitants, chômage nul, tous les logements raccordés.

| Terme | Juste construite | Après ~25 s à ×8 |
| --- | --- | --- |
| Base | +0,640 | +0,640 |
| Exigence liée à la taille | −0,200 | −0,200 |
| Couvertures des 6 services (total) | +0,043 | +0,088 |
| Pollution | −0,126 | −0,126 |
| Délinquance | −0,200 | −0,175 |
| Maladie | −0,095 | −0,089 |
| Bruit | −0,012 | −0,012 |
| **Moyenne (avant bornes 0–1)** | **+0,048** | **+0,125** |
| Moral affiché | 26 % | 18 % |

Le moral affiché est la moyenne après les bornes 0–1, donc différente de la ligne précédente.

**Causes, par ordre de poids :**

1. **Artefact du test (moitié du problème sur cette ville).** La ville automatique pose 18 centrales pour 3 609 de consommation, soit 21 600 de capacité : la pollution et la maladie qui en découlent font perdre environ 10 points. Avec 4 centrales, le moral passe de 18 à 27 %. Une vraie partie n'est pas forcément dans ce cas.
2. **L'exigence atteint son maximum dès 3 000 habitants.** Le terme −0,20 vaut `_pop / 3000`, plafonné à 1 : au-delà de 3 000 habitants, il pèse déjà de tout son poids.
3. **Les couvertures rapportent peu.** La couverture d'un service baisse en ligne droite jusqu'au bord de son rayon : `1 − d/(r+1)`. Un logement couvert reçoit donc en moyenne moins de la moitié du bonus. Les 6 services réunis apportent au mieux +0,65, et sur cette ville +0,09.
4. **Délinquance de base élevée** : environ −0,18 en moyenne, même avec 6 commissariats.
5. **Erreur passagère.** Si les effets passent avant les statistiques, la charge des services est calculée sur la population précédente : charge moyenne de 1 971 au lieu de 0,22 au premier calcul. Elle se corrige au cycle suivant.

**Pourquoi c'est important :** le moral règle aussi l'attractivité, les départs et la demande (`_advance_city`). Un moral bas fait partir les habitants, ce qui baisse les recettes et les services : la ville est poussée vers le déclin.

**Options chiffrées (PROPOSED : l'équilibrage est une décision du propriétaire, rien n'est appliqué)**

| Option | Ville du test (18 centrales) | Ville du test avec 4 centrales |
| --- | --- | --- |
| Actuel | 18 % | 27 % |
| A. Couverture en plateau : pleine jusqu'à la moitié du rayon, puis décroissante (`min(1, 2 × couverture)`) | 26 % | 37 % |
| B. Exigence progressive jusqu'à 25 000 habitants au lieu de 3 000 | 30 % | 43 % |
| A + B | 40 % | 53 % |

Indépendamment du choix :
- le test automatique devrait poser un nombre de centrales proportionné à la consommation ;
- l'erreur passagère de charge peut être corrigée sans effet sur l'équilibrage, sur accord.

### Gestion mis à jour sans reconstruction

`gestion.gd` ne recrée plus ses éléments à chaque rafraîchissement :
- les cartes d'indicateurs, les alertes et le panneau « Pourquoi ? » sont mis à jour sur place ;
- une couleur ou une police n'est réappliquée que si elle change, sinon le texte est remis en page pour rien ;
- les calculs partagés (facteurs du moral, couvertures) sont faits une fois par image ;
- le rafraîchissement périodique est sauté si la ville n'a pas changé : temps de jeu, argent, nombre de bâtiments, population, mois.

| Mesure (ici, sous Linux) | Avant | Après |
| --- | --- | --- |
| Rafraîchissement périodique, ville inchangée (pause) | ~20 ms | 0,02 ms |
| Rafraîchissement périodique, ville qui évolue | 46 ms (audit) | 6,4 – 8,6 ms |
| Ouverture d'un onglet | 15 – 25 ms | 4,2 – 7,4 ms |
| Onglet Bâtiments | — | 77 ms (non traité) |

**Cible de 5 ms : atteinte en pause et à l'ouverture des onglets, presque atteinte en jeu.** Le reste, environ 3,4 ms, vient du calcul des données de « Pourquoi ? » sur tous les logements, pas de l'affichage. Deux pistes, dans une phase suivante :
- calculer une fois par jour de jeu ;
- regrouper ce calcul avec celui de la simulation.

L'onglet Bâtiments (liste de 1 400 lignes) devra afficher les lignes par pages.

### Code retiré et petites corrections

- Ancien panneau Budget, caché et sans bouton depuis Gestion > Budget : `_budget_panel`, `_budget_labels`, `_build_budget_panel`, `_budget_row`, `_toggle_budget`, `_update_budget_panel`. Les fonctions d'impôts, de budget et d'emprunt restent : Gestion les utilise. L'interface compte 27 boutons invisibles de moins (252 au lieu de 279).
- `_cycle_view`, jamais appelée : la touche V et le menu Vue utilisent `_pick_view`.
- Test d'endurance : le message « laissez le téléphone allumé » devient « laissez le jeu tourner 30 minutes sans y toucher (PC sur secteur) ».

### Registre des données

`docs/REGISTRE_DONNEES.md` décrit chaque donnée : sauvegardée ou recalculée, propriétaire, fréquence, comportement au chargement. Il signale aussi des points à régler avant la sauvegarde version 6 :
- le numéro de version n'est jamais lu ;
- la satisfaction est remise à 0,5 au chargement ;
- le tutoriel ne garde pas sa progression.

## D4. Mesure sur le PC de référence et phase 1 (4 décembre 2026)

### Premier test d'endurance du propriétaire

Photo du rapport : 10 minutes, arrêté par « Fermer / arrêter ». La ville comptait 1 294 habitants à la fin.

| Mesure | Valeur |
| --- | --- |
| Temps d'image | 34,9 ms au début, 35,3 ms à la fin (+1 %), soit environ 28 img/s |
| Mémoire | 207 → 208 Mo (+0 %) : pas de fuite |
| Carte graphique | 34,4 ms par image |
| « CPU » affiché | 38,4 ms (voir plus bas : chiffre trompeur) |
| Verdict de l'outil | Stable dans la durée ; la carte graphique limite |

**Lecture :**
- **Le jeu est stable** : ni dégradation ni fuite de mémoire en 10 minutes.
- **L'objectif de 60 img/s n'est pas atteint.** La carte graphique met 34 ms par image, alors qu'il faudrait moins de 16,7 ms.

  Sur une petite ville, c'est beaucoup pour une GTX 1050 Ti. Deux causes possibles, à départager par la prochaine mesure :
  - le jeu tournait sur l'Intel UHD 630 ;
  - l'écran a une résolution élevée.
- **Correction de l'outil.** Le chiffre « CPU » venait de `Performance.TIME_PROCESS`. Il couvre tout le traitement de l'image, attente de la carte graphique comprise, et garde le pic de chaque seconde : il ne montrait pas le travail du processeur. Il est remplacé par le temps des scripts de l'image plus la préparation du rendu (`diagnostics.gd` `cpu_ms()`).
- **Le rapport indique désormais**, au début du rapport et du fichier `endurance.csv` :
  - la carte graphique (nom, fabricant, intégrée ou dédiée) ;
  - le rendu utilisé ;
  - la fenêtre, l'écran et sa fréquence ;
  - la résolution 3D, l'anticrénelage, la synchronisation verticale et la limite d'images.
- **« Mesurer les performances »** chiffre aussi désormais les ombres douces, le brouillard et le halo.

**Recommandation (PROPOSED) :** alléger le rendu avant la phase 2, d'après la prochaine mesure. Pistes, par ordre de gain attendu sur ce type de carte :
1. Résolution 3D à 75–85 % avec mise à l'échelle FSR.
2. Ombres : atlas de 2048 et distance plus courte.
3. Anticrénelage FXAA au lieu du MSAA.
4. Sonde de reflets coupée par défaut.
5. Qualité automatique active dès le démarrage.

Ces choix changent l'aspect du jeu : ils seront soumis au propriétaire avec les chiffres.

### Phase 1 livrée : ménages, population mixte, sauvegarde version 6

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Moral, réglage A + B | Exigence progressive jusqu'à 25 000 habitants ; couverture des services comptée pleine jusqu'à mi-rayon (`min(1, 2 × couverture)`). Couverture brute inchangée pour la santé, les incendies et les vues. Ville de test : 18 % → 36 % (49 % avec 4 centrales) | city_life.gd, city_data.gd, gestion.gd |
| Ménages | 6 profils (modeste, intermédiaire, aisé, étudiant, retraité, monoparental) avec leurs compositions ; ménages entiers à l'arrivée et au départ ; revenu mensuel = salaires + pensions + aides (chômage, enfants, revenu minimum), recalculé chaque jour de jeu | households.gd (nouveau), citizens.gd |
| Population mixte | Jusqu'à 10 000 habitants suivis un par un (`INDIV_MAX`). Le reste est suivi en groupes, répartis par immeuble selon la place libre, avec la composition des agents. Les emplois sont partagés au prorata des actifs. Tous les compteurs (chômage, impôts, fiche, piétons, voitures) incluent les groupes | citizens.gd |
| Sauvegarde version 6 | Agents et ménages enregistrés (rang du bâtiment, car les ids changent au chargement) ; satisfaction des bâtiments ; version lue, sauvegarde plus récente refusée. Une version 5 se charge comme avant | game_scene.gd, citizens.gd |
| Fiche bâtiment | Vrais habitants (agents + part des groupes), nombre de ménages et revenu moyen. L'ancienne formule étages × cases × 6 × occupation est retirée | game_ui.gd |
| Gestion, onglet Logement et social | Ménages suivis, habitants un par un et en groupes, revenu médian et moyen, part des revenus faibles, profils | gestion.gd |

**Critères d'acceptation de F1, mesurés ici sous Linux**
- [x] Chaque habitant suivi appartient à un ménage, et la somme des revenus égale salaires + pensions + aides, à l'euro près. Vérifié par `test_menages.gd` : 20 essais sur 20, sur une ville entière en agents, en population mixte, après une expulsion et après rechargement.
- [x] Une sauvegarde 5 se charge (`test_compat.gd`). Une sauvegarde 6 se recharge à l'identique : mêmes agents, ménages, profils, âges et emplois, chacun dans le même immeuble.
- [~] Coût :
  - calcul quotidien des ménages : 1,7 ms pour 4 100 agents, soit environ 4,2 ms prévues au plafond de 10 000 (sous la cible de 5 ms) ;
  - module complet par image : 0,22 ms pour 4 100 agents, soit environ 0,55 ms prévues à 10 000. C'est le module entier, pas seulement le surcoût ; le surcoût seul n'est pas isolé.
- [x] 20 captures (une nouvelle pour l'onglet Logement) et 252 boutons : aucune régression. Contrôles : 38 essais sur 38.
- [ ] Mesure sur le PC de référence avant et après : à refaire avec cette version.

**Pas fait dans cet incrément :**
- `events.gd`, le bus d'événements, reporté à la phase 2 avec les loyers ;
- la charge des services, qui reste estimée par la capacité × l'occupation (registre, point 6).

**Limite du test :** sur la ville de test, il y a plus d'emplois que d'actifs (chômage 0–1 %). L'égalité du chômage entre agents et groupes est vérifiée, mais seulement dans ce cas facile.

## D5. Phase 2 livrée : logement et économie (4 décembre 2026)

Demandée par le propriétaire : « Aplique 2. Phase 2 — Logement et économie ».

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Entreprises | Chaque commerce, bureau, usine et ferme abrite une entreprise : un type (5 commerces : Alimentation, Restauration, Mode, Services de proximité, Électronique ; 3 bureaux ; 3 industries, « Usine technologique » en nouvelle génération ; 3 fermes), une activité de 40 à 100 %, des comptes mensuels (chiffre d'affaires selon la clientèle et le revenu des ménages, les diplômés ou la demande de marchandises ; salaires, loyer des locaux et impôt). Rentable, elle embauche ; en perte, elle réduit ses effectifs, puis fait faillite sous −0,5 mois de charges : événement, article, bâtiment dégradé d'un cran, repreneur. Les postes de la ville = capacité × activité, au lieu d'un nombre fixe | economy.gd (nouveau), city_life.gd |
| Loyers et taux d'effort | Loyer par ménage selon sa taille, la valeur foncière du quartier et la génération du bâtiment (Ancien × 0,8, Récent × 1, Nouvelle × 1,35). Taux d'effort = loyer ÷ revenu ; indicateur « Taux d'effort » dans la vue d'ensemble de Gestion (bon ≤ 25 %, à surveiller ≤ 33 %), avec son Pourquoi | households.gd, gestion.gd |
| Logement social, logements libres, déménagements | Bouton sur la fiche d'un immeuble : loyers −50 %, réservé aux profils modestes, étudiants, retraités et monoparentaux ; la ville paie la différence (ligne d'entretien). Chaque jour, 1/30 des ménages font leurs comptes : au-delà de 40 % d'effort, ils cherchent moins cher ; sans solution et au-delà de 60 %, ils peuvent quitter la ville. Les arrivants choisissent un loyer à leur portée. Un immeuble évacué reloge ses ménages ailleurs quand c'est possible | citizens.gd, households.gd, city_life.gd, game_ui.gd |
| Générations | Noms Ancien / Récent / Nouvelle génération partout. Re-zoner plus haut fait monter d'**une** génération à la fois (chantier puis reconstruction) ; le loyer suit | city_life.gd, city_data.gd, game_scene.gd |
| Événements | `events.gd` : incendie, bâtiment détruit, faillite, palier, génération, logement social, évacuation, arrivée, départ, déménagement, entreprise créée. Les importants deviennent des articles du Quotidien ; les fréquents sont comptés et résumés chaque semaine (« La semaine en ville »). Les avalanches (fin de mois, faillites du même jour) donnent une seule ligne par type | events.gd (nouveau), city_data.gd, city_life.gd |
| Fiche et Gestion | Fiche d'un immeuble : génération, loyer, taux d'effort, places libres, bouton logement social. Fiche d'un bâtiment d'emploi : entreprise, activité, emplois, comptes, trésorerie. Gestion : indicateurs « Taux d'effort » et « Entreprises » (grille de 5 colonnes) ; tableaux Entreprises et Types (Économie) ; Loyers, Logements libres et sociaux (Logement) | game_ui.gd, gestion.gd |
| Sauvegarde version 7 | Entreprise (`et`, `ea`, `ec`) et logement social (`soc`) enregistrés avec chaque bâtiment. Une version 5 ou 6 se charge : les entreprises sont créées au premier jour | game_scene.gd, economy.gd |

**Calibrage** (sonde `outils/tests/sonde_phase2.gd`, 90 jours de jeu sur la ville de test) :
- loyer médian 540–560 €, revenu médian 2 900 €, taux d'effort médian 19 %, 16 à 20 % des ménages au-delà de 33 % ;
- marge moyenne des entreprises d'environ +10 % avec une demande normale ; une dizaine passe en difficulté au bout de deux mois.

Le premier essai donnait un effort de 8 % et aucune entreprise en perte : les indicateurs ne bougeaient jamais. Les montants restent des réglages de conception.

**Critères d'acceptation, mesurés ici sous Linux**
- [x] `test_phase2.gd`, 18 essais sur 18 :
  - une entreprise par bâtiment d'emploi, et des comptes qui s'additionnent ;
  - faillite ;
  - loyers Ancien < Récent < Nouvelle ;
  - loyers recalculés pour chaque ménage ;
  - logement social : loyers −50 %, aide comptée, jamais un ménage aisé, priorité aux modestes ;
  - déménagements vers moins cher, sinon départ ;
  - évacuation avec relogement ;
  - une génération à la fois ;
  - bilan hebdomadaire et regroupement des événements ;
  - sauvegarde 7 rechargée à l'identique ;
  - cohérence ménages, logements et compteurs après chaque étape.
- [x] Sans régression : `test_menages.gd` 20 sur 20, `test_compat.gd` (version 5), contrôles 38 sur 38, 22 captures (deux nouvelles : fiche d'un immeuble, fiche d'un commerce) et 252 boutons, dont les 3 connus de la Flânerie.
- [~] Coût : calcul quotidien des entreprises ≈ 5 à 8 ms pour 480 entreprises, ménages ≈ 4 à 6 ms pour 1 400 à 1 800 ménages. Ces calculs tournent une fois par jour de jeu (toutes les 4 min à × 1, toutes les 30 s à × 8), et non à chaque image. Les comptes des entreprises passent une image après la fin de journée : l'image la plus chargée de l'audit passe de 17,7 à 11,9 ms. Rien n'est ajouté au coût par image.
- [ ] Mesure sur le PC de référence : à refaire avec cette version.

**Pas fait dans cet incrément :**
- les modèles 3D propres à chaque génération (maisons, tours de verre, usines futuristes…) : c'est le lot visuel ; seul le nom « Usine technologique » est posé ;
- le marché immobilier (prix de vente) ;
- les ménages suivis en groupes (au-delà de 10 000) n'ont pas de loyer individuel : ils suivent la moyenne des agents.

**À savoir :**
- Sur la ville de test, la règle d'abandon existante (moral sous 25 % trois mois de suite) vide environ 250 immeubles à la fois au troisième mois : il y a une épidémie et aucun service de santé.
- Avant la phase 2, ces habitants disparaissaient. Désormais, environ 860 ménages sont relogés et environ 300 restent sans solution. La règle d'abandon elle-même n'a pas été changée.

## D6. Phase 3a livrée : mobilité (5 décembre 2026)

Demandée par le propriétaire : « Passe a la phase 3 ». Ses trois choix :
- **découpage 3a puis 3b** : 3a maintenant, 3b plus tard ;
- **places comptées** : une voiture qui arrive entre dans le bâtiment et disparaît ; chaque bâtiment a un nombre de places ; nouveau bâtiment Parking ; aucune voiture garée n'est dessinée ;
- **sauvegarde version 8**.

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Itinéraires | Le réseau routier devient un graphe (une case de route = un nœud). Distances par parcours en largeur, gardées en cache (900 champs, 4 nouveaux au plus par image) et vidées quand les routes changent. Tant qu'un champ n'est pas prêt, on estime à vol d'oiseau × 1,25 | routes.gd (nouveau), city_build.gd, game_scene.gd |
| Lieu de travail, école, sorties | Chaque actif employé a un employeur. On tire au sort 12 bâtiments qui ont encore un poste libre, et le plus proche par la route l'emporte. Postes = capacité × emplacement × activité de l'entreprise (phase 2), répartis entre agents et habitants en groupes. Chaque enfant a une école dans la limite des places (capacité × niveau × budget) ; sans place, il reste à la maison. Les sorties vont vers un commerce, ou un lieu de loisirs une fois sur trois. Un licenciement retire le salarié au trajet le plus long ; une entreprise qui réduit ses effectifs libère ses postes en trop | citizens.gd |
| Durée des trajets | Calculée sur l'itinéraire réel : 5 min de marche et de stationnement, plus la distance au rythme de la vitesse moyenne du trafic, −20 % avec une bonne desserte en bus, 60 min si la destination n'est pas reliée. La moyenne par logement remplace le calcul par rayon dans la fiche et dans « Trajet moyen » | citizens.gd, city_life.gd |
| Voitures de A à B | En mode trajets, chaque départ en voiture d'un habitant (travail, école, courses, loisirs, retour) entre dans une file. La simulation fait rouler un échantillon : autant de voitures que d'habitants au volant, dans la limite du réglage de qualité. Chaque voiture suit le plus court chemin vers sa destination et se gare à mi-rue en arrivant. Une voiture sans place réservée tourne quelques rues avant de se garer | city_sim.gd |
| Carrefours | Deux avenues qui se croisent : **feux**. Une rue qui débouche sur une avenue : **stop** (arrêt marqué de 0,6 s, puis on attend que les deux côtés soient libres ; au bout de 8 s, on s'insère). Entre rues : **priorité à droite** (on cède à qui vient de droite, au plus 3 s). Dans tous les cas, **un seul axe à la fois** dans le carrefour, ce qui empêche les voitures de se chevaucher. Les virages à 2 voies (carrefours de moins de 3 branches) n'ont pas de règle | city_sim.gd |
| Stationnement compté | Places : commerce, bureau, usine ou ferme = 0,45 par poste + 4 par case (+ 2 par case et par étage pour un commerce) ; loisirs 6 par case ; Parking public 150. En arrivant, une place est prise dans le bâtiment. Sinon, dans le Parking public libre le plus proche (6 cases au plus). Sinon, la voiture cherche : +8 min de trajet, et le bâtiment est noté « sans place ». La place est rendue au retour. Un enfant déposé à l'école ne se gare pas. Au-delà de 30 % de voitures sans place, la satisfaction de l'entreprise baisse (jusqu'à −0,15) | citizens.gd, city_life.gd |
| Bâtiment Parking | Service « Parking » (2 × 1 cases, 2 500 €, 60 €/mois, disponible dès le début) : asphalte, places marquées, guérite. Fiche : places occupées / 150 | city_data.gd, city_build.gd, game_ui.gd |
| Piétons avec destination | Les départs à pied deviennent des passants, de préférence près de la caméra. Ils suivent l'itinéraire case par case (rues seulement), tournent aux carrefours et attendent le vert avant de traverser aux feux. Les autres passants flânent comme avant | peds.gd |
| Gestion, fiche, alerte | Gestion > Mobilité : « Trajets d'hier par motif » avec la part de chaque mode ; « Stationnement » (arrivées, parkings publics, part sans place) ; « Voitures affichées » (sur les routes, arrivées, en recherche, arrêtées à un carrefour, durée moyenne, file) ; bouton Parking public. Alerte quand plus de 20 % des voitures n'ont pas de place, avec le levier Parking. Fiche d'un bâtiment d'emploi : places de stationnement occupées, part sans place la veille. Fiche d'une école : élèves inscrits | gestion.gd, game_ui.gd |
| Sauvegarde version 8 | Clé `people.work` : rang de l'employeur ou de l'école de chaque agent, −1 sinon. Une version 7 ou antérieure se charge : employeurs et écoles sont redonnés au fil du jeu (environ 2 700 sur 3 900 en 6 s) | citizens.gd, city_data.gd |

**Critères d'acceptation, mesurés ici sous Linux**
- [x] `test_phase3.gd`, 19 essais sur 19 :
  - chaque actif employé a un employeur ; les enfants ont une école ;
  - compteurs exacts, et jamais plus d'affectés que de places (marge de 10 %) ;
  - durées de trajet de 5 à 60 min ;
  - trajets comptés par motif ;
  - voitures qui roulent puis se garent ;
  - type de chaque carrefour conforme à la règle (ville de test : 16 feux, 52 stops, 42 priorités à droite) ;
  - jamais deux axes engagés en même temps dans un carrefour, sur 200 relevés ;
  - 5 à 15 % des voitures arrêtées à un carrefour, sans blocage ;
  - Parking construit ; ordre bâtiment → parking public → recherche ;
  - aucun bâtiment avec plus de voitures que de places ;
  - piétons sur des itinéraires de rues voisines ;
  - sauvegarde 8 rechargée à l'identique ; sauvegarde 7 chargée.
- [x] Sans régression :
  - `test_phase2.gd` 18 sur 18 ;
  - `test_menages.gd` 20 sur 20 ;
  - `test_compat.gd` et `test_run.gd` ;
  - contrôles 38 sur 38 ;
  - 24 captures, dont deux nouvelles : Gestion > Mobilité, et la rangée des services avec Parking (9 boutons, elle tient) ;
  - 253 boutons, tous reliés. L'audit compte désormais les boutons à tenir de la Flânerie, qui n'étaient pas de vrais défauts.
- [~] Coût :
  - habitants par image 0,55 ms ;
  - calcul quotidien des habitants 4 ms, puis 4,4 ms à l'image suivante pour les destinations et les employeurs ;
  - fin de journée 12,3 ms, contre 11,9 ms en phase 2 ;
  - onglet Mobilité 6,3 ms ;
  - environ 700 itinéraires calculés pendant le test.

  La simulation des voitures tourne sur un autre cœur, comme avant.
- [ ] Mesure sur le PC de référence : à refaire avec cette version.

**Choix faits pendant la réalisation (à valider) :**
- Les voitures affichées sont un **échantillon** des trajets en voiture. La file garde au plus 8 fois le nombre de voitures en route ; les trajets plus anciens sont oubliés et la ville ne se remplit pas de voitures en retard.
- Un stop « force le passage » après 8 s d'attente. Sans cela, une rue débouchant sur une avenue chargée restait bloquée.
- Feux seulement là où deux avenues se croisent : la première règle mettait des feux à tous les croisements touchant une avenue, et la ville de test n'avait alors aucun stop.

**Pas fait (phase 3b, comme convenu ; fait depuis, voir D7) :**
- passagers des bus ;
- changements de voie ;
- ronds-points ;
- sens uniques ;
- deux-roues, taxis et véhicules d'urgence.

**Autres limites :**
- Une voiture qui tourne à gauche n'occupe que l'axe d'où elle vient.
- Les habitants suivis en groupes (au-delà de 10 000) ajoutent au plus 4 voitures par trajet d'agent, avec un logement tiré au hasard.

## D7. Phase 3b livrée : fin de la mobilité (5 décembre 2026)

Demandée par le propriétaire : « Phase 3b, la fin de la mobilité ». Ses quatre choix :
- **ronds-points : outil sur un carrefour** (îlot central, céder le passage à l'entrée, payant, annulable) ;
- **sens uniques : rues seulement, tracés à la souris** ; avenues et autoroutes restent à double sens ;
- **avenues : 2 voies par sens, terre-plein étroit**, dépassements sur avenues et autoroutes ;
- **secours : visibles et prioritaires** ; l'issue d'un incendie ou d'une maladie reste calculée comme avant (le vrai délai d'arrivée comptera en phases 4–5).

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Sens uniques | Route > **Sens unique** (40 € par case) : on glisse le long d'une rue, dans le sens voulu ; flèches peintes, ligne centrale retirée. Le même tracé une deuxième fois rend le double sens (gratuit) ; dans l'autre sens, il inverse. Seulement sur une rue hors carrefour ; la règle disparaît si la route est effacée ou devient un carrefour. Le graphe des itinéraires devient orienté (distances vers une case par parcours inverse) ; les piétons, eux, passent dans les deux sens | city_data.gd, city_build.gd, routes.gd, city_sim.gd, peds.gd, game_scene.gd |
| Ronds-points | Route > **Rond-point** (1 500 €) : un clic sur un carrefour de rues ou d'avenues (3 branches ou plus, sans autoroute). Îlot planté, anneau marqué. Règle : on cède à qui est déjà engagé à gauche, puis on entre ; au bout de 3 s, on s'insère. Plusieurs voitures peuvent tourner en même temps | city_build.gd, city_sim.gd, building_kit.gd |
| 2 voies par sens | Avenues : deux voies par sens, terre-plein étroit planté un arbre sur deux, trottoirs et lampadaires repoussés. Autoroutes : deux voies par sens. Une voiture gênée par une plus lente passe sur la voie de gauche si elle est libre, puis se rabat | city_build.gd, city_sim.gd |
| Bus avec voyageurs | Un habitant prend le bus si une ligne en service a un arrêt à 6 cases au plus de son départ et de son arrivée (le rayon de la vue « Transports »). Il marche jusqu'à l'arrêt, attend (silhouettes sous l'abribus), monte (80 places par bus), descend à l'arrêt le plus proche de sa destination et finit à pied. Au-delà d'une heure d'attente, il renonce. Arrêt du bus de 2 à 8 s selon les montées et descentes. Le ticket reste gratuit | citizens.gd, fleet.gd |
| Deux-roues et taxis | Choix du mode à chaque départ : trajets courts surtout à pied ou à vélo ; plus longs, voiture (64 %), deux-roues sous 30 min, taxi (4 %). Un deux-roues ou un taxi ne cherche pas de place. Modèles 3D : vélo avec cycliste, taxi jaune avec enseigne | citizens.gd, city_sim.gd, building_kit.gd |
| Véhicules de secours | Toutes les 2 s de jeu : un camion de pompiers par bâtiment en feu, depuis la caserne la plus proche ; une ambulance vers un immeuble où la maladie dépasse 30 % (4 au plus) ; une patrouille de police vers une rue où la criminalité dépasse 30 % (3 au plus). Gyrophares clignotants. Sur place 20, 8 ou 2 s, puis retour à la base. Les voitures leur laissent les 3 carrefours suivants et se rangent à droite en ralentissant sur leur tronçon | fleet.gd, city_sim.gd, building_kit.gd |
| Gestion > Mobilité | Habitants dehors par mode (pied, bus, deux-roues, taxi) ; part de chaque mode dans les trajets d'hier ; tableau des lignes (arrêts, bus, à bord, en attente, montées d'hier, abandons) ; voies et priorités (dépassements, voitures arrêtées pour les secours, cases à sens unique, ronds-points) ; véhicules de secours (en intervention, départs par type) | gestion.gd |
| Sauvegarde version 9 | Clés `oneway` et `rbt` (grilles N×N en base64). Une version 8 ou antérieure se charge à double sens, sans rond-point. Annuler rétablit sens uniques et ronds-points | game_scene.gd, city_data.gd |

**Critères d'acceptation, mesurés ici sous Linux**
- [x] `test_phase3b.gd`, 26 essais sur 26 :
  - sens unique posé et payé ; dans la simulation, le sens interdit n'existe plus ; les voitures contournent (0 case à contresens), les piétons passent ;
  - deuxième tracé : double sens rétabli gratuitement ; tracé inverse ; Annuler ;
  - rond-point posé, payé, de type « céder le passage » dans la simulation ; retiré puis rétabli par Annuler ; règle retirée avec la route ;
  - ligne de bus en service ; voyageurs qui attendent puis montent ; trajets en bus comptés ; bilan de fin de journée ;
  - deux-roues et taxis dans la circulation ; dépassements sur les avenues ; jamais plus de 2 voies par sens ;
  - camion de pompiers envoyé et visible ; des voitures s'arrêtent pour le laisser passer ;
  - sauvegarde 9 rechargée à l'identique ; sauvegarde 8 chargée à double sens, la circulation repart.
- [x] Sans régression :
  - `test_phase3.gd` 19 sur 19 ; `test_phase2.gd` 18 sur 18 ; `test_menages.gd` 20 sur 20 ;
  - `test_compat.gd` (l'emplacement 3, écrit en version 8 avant cette phase, se recharge) et `test_run.gd` ;
  - contrôles 38 sur 38 ;
  - 24 captures ; Gestion > Mobilité tient avec ses nouveaux tableaux ;
  - 255 boutons, tous reliés (les 2 nouveaux boutons de route compris).
- [~] Coût :
  - fin de journée 11,7 ms (12,3 ms en phase 3a) ;
  - onglet Mobilité 7,6 ms (6,3 ms en phase 3a) ;
  - habitants par image 0,54 ms, inchangé.

  Les voies, ronds-points et sens uniques tournent dans la simulation des voitures, sur un autre cœur ; bus et secours restent sur le fil principal (« bus et camions » dans la mesure des performances).
- [ ] Mesure sur le PC de référence : à refaire avec cette version.

**Choix faits pendant la réalisation (à valider) :**
- **Rayon de marche jusqu'à l'arrêt : 6 cases**, celui de la vue « Transports ». Avec 4 cases, une ligne de 4 arrêts ne prenait presque personne.
- Un voyageur renonce au bout d'**une heure** d'attente (bus plein ou trop rare) ; il est compté dans « Ont renoncé hier ».
- Sur un rond-point, une voiture s'insère d'elle-même au bout de 3 s, comme à la priorité à droite.
- Les patrouilles de police partent au hasard vers une rue à criminalité élevée (une chance sur trois toutes les 2 s) ; elles ne changent pas encore la criminalité.

**Limites :**
- Les secours suivent l'itinéraire sur la route mais roulent au-dessus de la circulation (ils ne sont pas dans la simulation des voitures). Les voitures leur font place ; un secours n'est jamais bloqué.
- Les voyageurs qui attendent et ceux qui sont à bord ne sont pas sauvegardés.
- Une ligne ne prend que les habitants dont le départ **et** l'arrivée sont près d'un de ses arrêts ; pas de correspondance entre deux lignes.

## D8. Phases 4 et 5 livrées : social et secours (5 décembre 2026)

Demandées par le propriétaire : « Phases 4 et 5, social et secours ». Ses quatre choix :
- **tout d'un coup** : une seule livraison, une seule version de sauvegarde (10) ;
- **éclairage : électricité + budget**. Une rue est éclairée la nuit si son réseau routier a une centrale. Une ligne de budget « Éclairage public » (50–150 %), payée par case de route, règle l'intensité ;
- **secours : le délai décide, des blessés, pas de morts**. Un incendie progresse jusqu'à l'arrivée du camion. Un malaise finit soigné ou hospitalisé selon le délai. Un accident bloque la rue jusqu'à l'arrivée des secours. Chaque caserne a un nombre de véhicules ;
- **déchets et eaux usées comme l'eau, avec des bennes**. Décharge (puis Incinérateur au palier Bourg) et Station d'épuration ont une capacité par réseau routier. Le manque fait baisser le moral, augmente la maladie et pollue sur place. Des bennes sont visibles. Les anciennes villes ont 30 jours de jeu sans pénalité.

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Éclairage public | Une case de route est éclairée si son réseau routier contient une centrale en service. Intensité = budget « Éclairage public » (50–150 %). Coût : 0,6 € par case de route éclairée et par mois × budget. Les lampadaires d'une rue sans courant restent éteints, sans halo. Nouvelle vue **Éclairage** : rues éclairées en jaune, rues sombres en bleu nuit. La lumière de chaque case (meilleure rue voisine : pleine à 1 case, 80 % à 2 cases) n'est recalculée que si les rues éclairées ou le budget changent | city_data.gd, city_build.gd, city_life.gd, gestion.gd |
| Délinquance par quartier | La carte est découpée en **64 quartiers** de 8 × 8 cases (A1 à H8). Délinquance d'une case = 0,42 − 0,6 × police + 0,35 × (1 − valeur foncière) + 0,35 × chômage du quartier + 0,25 × misère + 0,25 × obscurité − 0,08 × surplus d'éclairage − apaisement du quartier. Dans un logement, le chômage compte pour moitié celui du quartier, pour moitié celui de l'immeuble. Gestion > Cadre de vie : quartier le plus touché, quartiers au-delà de 35 %. La fiche d'un bâtiment donne son quartier et sa délinquance | city_life.gd, gestion.gd, game_ui.gd |
| Secours (`dispatch.gd`, nouveau) | Incidents : **incendie** (bâtiment en feu), **malaise** (selon les habitants et la maladie), **accident** (sur une case de route où roule une voiture, plus fréquent dans les bouchons, jamais sur l'autoroute), **cambriolage** (quartiers au-delà de 30 % de délinquance). Envoi du véhicule libre de la caserne, de l'hôpital ou du commissariat le plus proche par la route ; s'il n'y en a pas, l'incident attend. Véhicules par station : 2, 3 au niveau 2, 5 au niveau 3, × budget (au plus × 1,5). Patrouilles toutes les 8 s vers les quartiers les plus touchés | dispatch.gd, fleet.gd, city_life.gd |
| Résultat selon le délai | **Incendie** : sauvé à 40 s au plus, endommagé au-delà (déclin + 1), bâtiment perdu si personne n'arrive en 80 s (il peut gagner un voisin, 35 %). **Malaise** : soigné à 25 s, hospitalisé à 60 s, « état grave » au-delà ou sans ambulance au bout de 120 s (moral du bâtiment − 0,1, article). **Accident** : deux voitures accidentées bloquent la rue ; les secours dégagent en 10 s sur place ; sans secours, la rue se libère seule au bout de 90 s. **Cambriolage** : auteurs interpellés si la police arrive en 30 s, sinon partis au bout de 60 s (perte 80 à 380 €, moral − 0,1). Une interpellation (+ 0,08) ou une patrouille (+ 0,03) apaise le quartier (au plus 0,15, s'estompe de 15 % par jour). Aucun décès | dispatch.gd |
| Déchets et eaux usées | **Décharge** (2 × 2, 4 000 €, 700 unités, agrandissable), **Incinérateur** (2 × 1, 12 000 €, 1 800 unités, palier Bourg), **Station d'épuration** (2 × 2, 7 000 €, 700 unités, agrandissable). Capacité par réseau routier, comme l'eau ; besoin de chaque bâtiment calculé comme celui de l'eau. Sans collecte ou sans raccordement, une fois la grâce passée : moral − 0,15 par réseau manquant, maladie + 0,1 (déchets) et + 0,12 (eaux usées), pollution sur place. Les installations polluent leur voisinage (décharge surtout, moins à chaque niveau). Bennes à ordures visibles entre la décharge et les rues desservies (12 au plus). Vues **Déchets** et **Eaux usées** | city_data.gd, city_build.gd, city_life.gd, fleet.gd, building_kit.gd |
| Gestion > Cadre de vie | Délinquance par quartier, éclairage, secours d'hier (nombre, délai moyen, en cours, par type), résultats depuis le début, véhicules de secours (sortis sur le total), déchets et eaux usées (capacité utilisée, bâtiments non desservis), boutons vers les vues et les nouveaux bâtiments. Alertes : déchets ou eaux usées manquants, incidents qui ont attendu un véhicule, rues non éclairées. Budget : ligne « Éclairage public » et « dont éclairage public » dans le bilan | gestion.gd |
| Sauvegarde version 10 | Clés `grace` (jour de fin de la période sans pénalité) et `dispatch` (résultats depuis le début et ceux de la veille) ; `budget` gagne les clés 25, 26, 27 et 30. Une version 1 à 9 se charge avec 30 jours de grâce à partir du jour chargé ; les incidents en cours ne sont pas sauvegardés | game_scene.gd, city_data.gd, dispatch.gd |

**Critères d'acceptation, mesurés ici sous Linux**
- [x] `test_phase45.gd`, 29 essais sur 29 :
  - éclairage : rue éclairée avec une centrale sur le réseau, sombre sans ; intensité selon le budget ; coût compté ;
  - délinquance : formule par quartier, plus forte dans un quartier au chômage et dans le noir, plus faible avec la police ;
  - véhicules par station selon le niveau et le budget ; véhicules limités : un incident attend ;
  - incendie sauvé, incendie perdu ; malaise soigné, hospitalisé, état grave ; accident : épave posée, rue bloquée puis dégagée ; cambriolage ; incidents générés ; patrouilles ;
  - réseaux de déchets et d'eaux usées, bennes, période de grâce ;
  - sauvegarde 10 rechargée à l'identique ; sauvegarde 9 chargée avec 30 jours de grâce.
- [x] Sans régression :
  - `test_phase3b.gd` 26 sur 26 ; `test_phase3.gd` 19 sur 19 ; `test_phase2.gd` 18 sur 18 ; `test_menages.gd` 20 sur 20 ;
  - `test_compat.gd` et `test_run.gd` ;
  - contrôles 38 sur 38 ;
  - 25 captures, dont la nouvelle « Cadre de vie » ; la barre Service (12 boutons) et le menu Vue (14 vues) tiennent à l'écran ;
  - 261 boutons, tous reliés.
- [~] Coût :
  - réseaux 3,8 ms (l'éclairage compris, 0,34 ms quand rien ne change) ;
  - valeur foncière et délinquance 3,7 ms ;
  - secours 0,4 ms ;
  - fin de journée 11,4 ms (11,7 ms en phase 3b).

  Une seule étape des effets passe par image ; aucune ne dépasse 4 ms.
- [ ] Mesure sur le PC de référence : à refaire avec cette version.

**Choix faits pendant la réalisation (à valider) :**
- **Les délais sont en secondes de jeu.** Une journée dure 120 s, alors que les véhicules roulent à vitesse réelle : un délai en minutes de jeu n'aurait pas de sens. Les seuils sont 40/80 s (incendie), 25/60/120 s (malaise), 30/60 s (cambriolage), 10/90 s (accident).
- Véhicules par station : 2, 3, 5 selon le niveau, multipliés par le budget.
- Pénalité de **− 0,15 de moral par réseau manquant**. À − 0,25, le moral de la ville de test tombait de 32 % à 1 %. À − 0,15, il tombe à 3 %, soit le niveau d'une ville sans eau.
- **30 jours de grâce** pour les villes chargées d'une ancienne sauvegarde et pour les villes nouvelles.
- Les patrouilles et les interpellations apaisent le quartier (jusqu'à − 15 points de délinquance), un effet qui s'estompe.
- Les cambriolages et les accidents de bouchon tirés au sort pour toute la ville (phase 2) sont remplacés par les incidents localisés.
- La couverture des pompiers réduit toujours le risque d'incendie ; c'est le délai d'arrivée qui décide de l'issue.

**Limites :**
- Les incidents en cours, les épaves et les bennes ne sont pas sauvegardés : ils repartent de zéro au chargement.
- La délinquance de la ville de test reste élevée (environ 60–70 %), comme avant cette phase. Elle baisse avec la police, l'éclairage et l'emploi ; le réglage d'ensemble reste à faire selon votre ressenti.
- Les secours roulent toujours au-dessus de la circulation (phase 3b). Une épave bloque, elle, les voitures de la simulation.

## D9. Sol Terrain3D à la place de HTerrain (5 décembre 2026)

Demandé par le propriétaire : « utiliser Terrain3D au lieu de HTerrain ». Module fourni : Terrain3D 1.1.0 (licence MIT), chargé sans erreur par Godot 4.7.2.

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Module | `addons/terrain_3d` (extension native). Bibliothèques gardées : Windows et Linux 64 bits ; les autres plateformes sont retirées. Le plugin d'éditeur n'est pas activé : il n'est pas nécessaire au jeu | addons/terrain_3d |
| Sol | `_t3d_build()` remplace `_ht_build()`. Le nœud est créé par `ClassDB` : sans le module, le jeu prend le maillage de secours. 512 × 512 points (≈ 2,7 m), 2 × 2 régions de 256. Hauteurs identiques (cases constructibles à 0 m). Textures herbe, roche, sable et neige (base, surcouche et mélange dans la carte de contrôle). Teintes des prairies et des champs dans la carte de couleur. Pas de collision Terrain3D : le jeu lit les hauteurs lui-même. Rien n'est dessiné au-delà : l'anneau lointain prend le relais | city_terrain.gd, city_data.gd |
| Herbe 3D | Cartes texturées générées par Terrain3D, environ 65 000 touffes sur les collines et la campagne autour de la carte, visibles jusqu'à 90 m. Coupées par le réglage « Herbe » et à partir de la qualité 2 | city_terrain.gd, game_ui.gd, diagnostics.gd |
| Code retiré | Le chemin HTerrain (`HT_DIR`, `_ht_build`, `use_hterrain`, `hterrain_grass`, `_ht_grass_node`) | city_terrain.gd, city_data.gd |
| Sauvegarde | Inchangée (version 10) : le sol est recalculé à partir de la carte et de la graine | — |

**Vérifié ici, sous Linux :**
- module chargé ; captures de la carte Montagnes, de loin et de près ;
- tests passés après le changement : phases 4-5 29 sur 29, phase 3b 26 sur 26, phase 3a 19 sur 19, phase 2 18 sur 18, ménages 20 sur 20, `test_compat`.
- génération du sol : environ 1,4 s de plus par carte (mesuré sans affichage).

**Non testé, à la demande du propriétaire :** `test_run`, `test_audit`, `prof_gestion`, `test_input` et `test_ui`.

**Limites :**
- l'herbe 3D est clairsemée et un peu sombre de près (réglable) ;
- il faut ouvrir le projet une fois dans l'éditeur pour que Godot enregistre le module ;
- HTerrain (`addons/zylann.hterrain`) n'est plus utilisé et peut être supprimé.

## D10. Graphismes plus réalistes, lot 1 : ville et lumière (5 décembre 2026)

Demandé par le propriétaire : « rendre tous les graphismes, assets compris, plus réalistes (couleurs, lumière, détails, textures plus fines) ». Ses choix : **réalisme maximal** (quitte à perdre des images par seconde) et **la ville d'abord**, la nature ensuite (lot 2).

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Textures | `outils/gen_textures.py` (nouveau, Python + numpy) calcule 11 matériaux PBR en 1024 × 1024, répétables sans raccord : couleur, relief (normales) et rugosité. Façade (enduit lisse et joints), briques, crépi, tuiles canal (mousse, salissures), asphalte (granulats, fissures, rapiéçages), dalles de trottoir, et pour le sol herbe, roche, sable, neige, terre. Ils sont écrits dans `textures/`, que le jeu lisait déjà sans qu'il ait jamais été rempli. Aucune photo, aucun téléchargement. Le site de textures libres ambientCG n'était pas accessible depuis l'environnement de travail | outils/gen_textures.py, textures/ |
| Lumière | Occlusion ambiante (SSAO), lumière renvoyée (SSIL), reflets à l'écran (SSR), ombres en 4 cascades plus douces (pénombre, filtre moyen), exposition et blanc ajustés. Heure dorée le matin et le soir : soleil orangé plus fort, ombres moins bleues, brume chaude | city_terrain.gd |
| Qualité automatique | Elle coupe d'abord les reflets (niveau 1), puis la lumière renvoyée (niveau 2), puis l'occlusion et 2 cascades d'ombres (niveau 3) | diagnostics.gd, game_ui.gd |
| Outil de capture | `outils/tests/capture_ville.gd` : la même ville (graine fixe) en vue haute, rue, quartier, soir et nuit, pour comparer avant et après | outils/tests |

**Vérifié ici :** rendu Forward+ (le même que sur votre PC) avec un pilote Vulkan logiciel ; captures avant et après ; le jeu démarre et charge les textures (« textures réalistes façade = OUI »).
**Non mesuré :** le coût sur la GTX 1050 Ti. L'occlusion, la lumière renvoyée, les reflets et les ombres en 4 cascades coûtent typiquement plusieurs millisecondes par image en 1080p. **Tests automatiques non relancés.**

**Reste pour le lot 2 :** sol et eau (Terrain3D avec la terre, berges, chemins), végétation (haies, fleurs, lisières), et des détails sur les bâtiments (toits d'ardoise, terrains à bâtir encore en aplats de couleur), le mobilier et les véhicules.

## D11. Graphismes plus réalistes, lot 2 : nature et détails (5 décembre 2026)

| Élément | Fait | Fichiers |
| --- | --- | --- |
| Sol Terrain3D | 5e texture « terre ». Berges en terre humide, plus sombre et plus brillante (sable sur le littoral). Fond sableux sous l'eau, avec de la vase par endroits. Chemins de terre dans la campagne. Sous-bois sombre, terre et feuilles sous les forêts. Les textures utilisent leurs vraies normales et leur rugosité, et ne se répètent plus visiblement (rotation et décalage) | city_terrain.gd |
| Textures | Nouvelle texture d'ardoise (`roof_slate`). La roche a été refaite en pans cassés et fissurés (elle ressemblait à du sable ridé) | outils/gen_textures.py |
| Végétation | Haies le long des champs autour de la carte. Buissons aux lisières des forêts (environ 2 000 au total, visibles jusqu'à 380 m, avec ombres). Fleurs des prés (coquelicots, marguerites, boutons d'or, environ 1 000 à 3 000) : Terrain3D les instancie et elles se coupent avec l'herbe 3D | city_terrain.gd, building_kit.gd |
| Eau | Couleur selon la profondeur (sable, vert d'eau, bleu sombre). Petites rides qui font scintiller le soleil. Reflets de lumière dansants sur les hauts-fonds. Reflet du ciel selon l'angle de vue (fresnel). Écume plus vivante sur les rives | city_data.gd |
| Toits | Les toits d'ardoise et les toits sombres reçoivent la texture d'ardoise (couleur, relief, rugosité) | city_build.gd |
| Terrains à bâtir | Les aplats de couleur sont remplacés par un terrain éclairé : herbe fauchée en bandes, cordeau à la couleur de la zone, piquets aux coins. La zone reste lisible | city_data.gd, city_build.gd |

**Vérifié ici :** rendu Forward+ (pilote Vulkan logiciel), captures de la ville et de la campagne. Génération d'une carte sans affichage : 2,9 s avec Terrain3D et le décor, contre 1,4 s pour le sol de secours.
**Non fait :** véhicules et mobilier urbain, inchangés. **Tests automatiques non relancés.** Coût non mesuré sur la GTX 1050 Ti.

## E. Plan d'intégration

L'ordre recommandé suit les dépendances, pas les thèmes : on ne peut pas calculer un loyer sans revenu, ni une faillite sans entreprise, ni un délai de secours sans trajet. Chaque étape reste dans les fichiers existants ; seuls quatre modules nouveaux sont nécessaires.

**Nouveaux modules (PROPOSED)**

| Module | Rôle | Remplace ou étend |
| --- | --- | --- |
| events.gd | Bus d'événements : signaux typés (incendie, faillite, déménagement, crise) écoutés par journal, missions et Gestion | Les appels directs `_log_event` et les recherches faites par Gestion |
| households.gd | Ménages : profil, revenu, loyer, taux d'effort, décisions mensuelles par lots | Étend citizens.gd (un agent appartient à un ménage) |
| economy.gd | Entreprises par bâtiment d'emploi : postes, salaires, chiffre d'affaires, faillite, types de commerces | Remplace la capacité d'emplois fixe et la clientèle de city_life.gd |
| dispatch.gd | Incidents et secours : file d'attente, véhicule, itinéraire, délai, résultat | Étend fleet.gd (même pathfinding que les bus) et l'incendie de city_life.gd |

**Ordre technique**

1. **Phase 0 — Portage Windows et stabilisation** : contrôles souris et clavier, interface et réglages de PC, export Windows (section D2) ; mesure sur le PC de référence (journal de performance, 30 min), cause du moral à 0–17 %, Gestion mis à jour sans reconstruction, retrait de l'ancien panneau Budget et de `_cycle_view`, registre des données (source, propriétaire, fréquence, sauvegarde).
2. **Phase 1 — Socle** : events.gd, households.gd (revenus et profils), sauvegarde version 6, fiche bâtiment alignée sur les vrais habitants.
3. **Phase 2 — Logement et économie (livrée, D5)** : economy.gd, loyers par quartier, taux d'effort, vacance, logement social, déménagements ; indicateur « Taux d'effort » dans Gestion.
4. **Phase 3 — Mobilité** (3a livrée, voir D6 ; 3b à faire : bus avec passagers, voies, ronds-points, sens uniques, deux-roues, taxis, urgences) : trajets avec origine et destination depuis citizens.gd, cache d'itinéraires, piétons pilotés par les agents, priorités et stationnement dans city_sim.gd.
5. **Phase 4–5 — Social et secours** : parcours de réinsertion, délinquance contextuelle, dispatch.gd avec ambulances ; déchets et eaux usées comme réseaux à capacité.
6. **Phase 6–7 — Environnement et politique** : saisons dans weather.gd, catastrophes, élections tous les 4 ans de jeu, conjoncture.
7. **Phase 8–9 — Pilotage et finition** : comparaison avant/après, coûts et effets secondaires de chaque levier, sauvegarde automatique.

**Fichiers modifiés par phase**

- Phase 0 (portage, fait) : game_scene.gd, game_ui.gd, flanerie.gd, missions.gd (infobulles), tutorial.gd, loading.gd, gestion.gd, fleet.gd, diagnostics.gd (textes), outils/tests/test_ui.gd ; nouveaux : project.godot, export_presets.cfg, outils/tex_pack.ps1, outils/tests/test_input.gd, test_compat.gd, test_ui_rapide.gd.
- Phase 0 (stabilisation, fait) : gestion.gd, game_scene.gd, city_life.gd, city_data.gd, diagnostics.gd ; nouveaux : docs/REGISTRE_DONNEES.md, outils/tests/diag_moral.gd, outils/tests/prof_gestion.gd.
- Phase 1 : citizens.gd, city_data.gd, game_scene.gd (sauvegarde), game_ui.gd (fiche).
- Phase 2 (fait, voir D5) : city_life.gd, city_data.gd, citizens.gd, households.gd, game_scene.gd, game_ui.gd, gestion.gd ; nouveaux : events.gd, economy.gd, outils/tests/test_phase2.gd, outils/tests/sonde_phase2.gd.
- Phase 3 : city_sim.gd, peds.gd, fleet.gd, citizens.gd.

**À réutiliser tel quel :** agenda et modes de transport de citizens.gd, trafic et feux de city_sim.gd, itinéraires des bus de fleet.gd, couverture des services, valeur foncière, quartiers nommés de missions.gd, Pourquoi et leviers de gestion.gd, charte et animations.

**Risques et protections**

| Risque | Protection |
| --- | --- |
| Casser les anciennes sauvegardes | Lecture version 5 conservée ; ménages reconstruits si absents ; test de chargement d'une partie 5 à chaque livraison |
| Chute des performances | Mesure avant/après chaque phase (test_audit + journal sur le PC de référence) ; décisions lentes par lots journaliers ou mensuels |
| Statistiques contradictoires | Un seul propriétaire par donnée, inscrit au registre ; les autres modules lisent sans écrire |
| Effondrement irréversible | Chaque boucle de déclin a un frein : aides, logement social, arrivée de nouveaux ménages, conjoncture qui se retourne |
| Régression d'interface | Captures automatiques des 19 écrans et contrôle des boutons à chaque livraison |
| Copie du projet perdue | Zip complet avant chaque modification structurelle, dans un dossier de sauvegarde sur le PC (emplacement à choisir par le propriétaire) |
| Régression des contrôles | Le code tactile reste en place (non maintenu) ; les contrôles souris et clavier sont ajoutés à côté, sans réécrire les outils existants |

## Générations des bâtiments (décision du propriétaire, 4 décembre 2026)

Les trois niveaux de zone deviennent trois générations : **Rural → Ancien**, **Ville → Récent**, **Grande ville → Nouvelle génération**. Chaque génération a son type de bâtiment par zone ; les 3 variantes visuelles par niveau restent, dans le style de leur génération. Le loyer (phase 2) dépend de la génération.

| Zone | Ancien (ex-Rural) | Récent (ex-Ville) | Nouvelle génération (ex-Grande ville) |
| --- | --- | --- | --- |
| Résidentiel | Maisons | Immeubles d'habitation simples | Immeubles d'habitation stylisés nouvelle génération |
| Commerce | Petits commerces | Centres commerciaux, bâtiments longs | Grandes tours de verre et longs bâtiments à écrans |
| Bureaux | Petits bâtiments | Grands bâtiments longs | Tours de bureaux en verre stylisées |
| Industrie | Petites usines | Grandes usines | Usines technologiques longues et larges, aspect futuriste |

Agriculture : non concernée, elle garde un seul niveau.

**Passage d'une génération à l'autre :** en re-zonant, le joueur fait passer un quartier d'Ancien à Récent, puis de Récent à Nouvelle génération. Les bâtiments concernés sont remplacés par un chantier, puis reconstruits dans le style et avec le loyer de la nouvelle génération. À vérifier : réutiliser le chantier de surélévation existant (city_build.gd).

## F. Première livraison proposée

### F0. Livraison préalable (VALIDÉE) : « Portage Windows »

Sans portage, le jeu n'est pas jouable à la souris : cette livraison passe donc avant tout le reste. Elle ne touche ni à la simulation, ni au trafic, ni aux sauvegardes. Contenu, critères et état des tests : section D2.

### F1. Premier incrément (LIVRÉ, voir D4) : « Stabilisation + Ménages et revenus »

Sans toucher au trafic, au rendu ni à l'organisation de l'interface. Il pose le socle (ménage, revenu, événements, sauvegarde 6) dont dépendent les loyers, les entreprises et le taux d'effort.

**Contenu**

1. Correctifs de phase 0 : **faits** (section D3), sauf le réglage du moral, qui attend le choix du propriétaire.
2. events.gd : 5 événements de départ (incendie, expulsion, nouveau ménage, départ de la ville, palier atteint), branchés sur le journal.
3. households.gd : chaque agent reçoit un ménage ; 6 profils (modeste, intermédiaire, aisé, étudiant, retraité, monoparental) ; revenu = salaires des actifs employés + pensions + aides, calculé par lots une fois par jour.
4. La fiche bâtiment et le calcul des effets utilisent le vrai nombre d'habitants (fin du doublon de la section B).
5. Sauvegarde version 6 : agents et ménages enregistrés ; une partie version 5 se charge et reçoit des ménages reconstruits.
6. Gestion, onglet Logement et social : répartition des ménages par profil et revenu médian, lus dans households.gd.

**Hors périmètre de cet incrément :** loyers, marché immobilier, entreprises, secours, saisons, nouveaux modèles de bâtiments. Ils viennent aux phases 2 à 6 et au lot visuel.

**Critères d'acceptation**

- [x] Test automatique : chaque habitant appartient à un ménage ; la somme des revenus des ménages égale celle des actifs employés, pensions et aides.
- [x] Une sauvegarde version 5 se charge sans erreur ; une version 6 se recharge à l'identique (habitants, ménages, emplois).
- [~] Coût supplémentaire mesuré sur PC : moins de 0,5 ms par image en moyenne ; pic journalier sous 5 ms (voir D4).
- [x] Les captures (20 désormais) et le contrôle des 252 boutons ne montrent aucune régression.
- [ ] Mesure sur le PC de référence avant et après, fournie par le propriétaire (seule validation possible sur la machine cible).

**Limites connues :** mes tests tournent sous Linux, avec un rendu logiciel et sans écran : pas de test possible de mon côté sous Windows, sur la carte graphique du PC de référence ni avec une vraie souris ; ces validations reviennent au propriétaire. Les profils et revenus de départ sont des paramètres de conception réglables, pas des données réelles.

Aucune modification n'est lancée avant validation de ce plan.

## D12 — Graphismes lot 3 (ville)
- Nouvelles textures procédurales (`outils/gen_textures.py`) : concrete, stone, paving, wood, roof_flat.
- `city_build._apply_triplanar()` applique albedo/normal/rugosité en triplanaire monde aux matériaux du kit : béton (balcons, socles, barrières, bordures), pierre, pavés, bois (entrées, granges), brique.
- Aucun changement de données ni de sauvegarde ; sans le dossier `textures/`, les couleurs unies restent.
- Tests automatiques non relancés (demande du propriétaire) ; capture Forward+ vérifiée (`capture_ville.gd -- lot3`).

## D13 — Extensions ajoutées
- addons/PlantGenerator (1.0.0), addons/SunshineClouds2 (2.7), addons/simplegrasstextured (2.1.1), activées dans `[editor_plugins]` avec terrain_3d.
- SunshineClouds.cs retiré (version C#, inutile sans Godot .NET, source d'erreurs) ; dossier .vs retiré.
- Import et ouverture de l'éditeur : aucune erreur. Pas encore branchées dans le jeu.

## D14 — Chantiers, incendies, alertes
- Alertes : pictogrammes dans un cercle transparent cerclé de rouge (city_build `_alerts_of`, `_build_markers`) : goutte (eau), éclair (électricité), insigne (police : criminalité > 0,45 et couverture police < 0,25), casque de pompier (incendie, pulsant), croix (malades : santé > 0,45, couverture < 0,25), « ! » gris (abandon). 2 alertes max par bâtiment, empilées.
- Chantiers : échafaudage avec travées, diagonales, planchers bois, filets verts ; poussière en particules (20 chantiers les plus proches de la caméra).
- Incendies : flammes, fumée, braises en particules et lueur vacillante (12 incendies les plus proches). Effets coupés au-delà de 650 m.
- Test visuel : `outils/tests/capture_fx.gd`. Aucune donnée de sauvegarde modifiée.

## D15 — Points de vie et variantes de bâtiments
- `hp` (0–100, absent = 100) et `soot` (suie 0–1) par bâtiment ; sauvegardés en clés facultatives `hp`, `so` (version de sauvegarde inchangée : anciennes parties compatibles).
- Usure par jour (city_life `_daily_wear`) : criminalité jusqu'à 0,12 PV/j, maladie jusqu'à 0,08 PV/j (au-delà de 0,2) ; réparation 0,4 PV/j et effacement de la suie si le bâtiment est desservi et calme. À 0 PV : effondrement.
- Incendie : dispatch `_burn` retire 100 PV en FIRE_LOST (80 s) et noircit (suie pleine en 30 s) ; à 0 PV le bâtiment brûle (`_fire_destroy`). Sans dispatch : 45 PV par jour de feu.
- Affichage : données de MultiMesh (INSTANCE_CUSTOM) sur volumes et modules ; FACADE_SHADER : fissures, enduit éclaté, vitres cassées (lointain), suie ; GLASS_SHADER : vitres brisées avec éclats, verre noirci. Rafraîchi par paliers de 5 PV / 0,05 de suie.
- Fiche du bâtiment : « État : N / 100 PV ».
- Variantes : largeur/profondeur 84–100 %, hauteur ±1 étage (affichage seul), 11 teintes de façade réalistes mêlées à la couleur du lot.
- Vérification : scripts analysés sans erreur ; capture avec un incendie OK ; une capture rapprochée a planté le rendu logiciel (lavapipe) de l'environnement de test — à vérifier sur la vraie carte graphique.

## D16 — Gestion d'état (suite à l'audit statique du 9 décembre 2026)
Défauts vérifiés dans le code puis corrigés :
1. **Véhicules gardés d'une ville à l'autre** (confirmé : `clear_emergencies` garde les types < K_FIRE, donc les camions de livraison K_TRUCK ; `rebuild` ne retire que les bus). Nouveau `fleet.reset_city()` (véhicules, voyageurs, lignes, itinéraires, compteurs livraisons/collectes, affichage) appelé par `_clear_city()` et au chargement.
2. **Incidents en cours perdus au chargement.** `dispatch.save_data(index_of)` enregistre les incidents ouverts (`open` : type, bâtiment par rang, case, âge, besoins, arrivées, état) ; `load_data(d, ids)` les rattache aux nouveaux ids, remet les épaves ; les secours qui roulaient repartent de leur station (les véhicules eux-mêmes ne sont pas sauvegardés). Clé facultative : format 10 inchangé.
3. **Sauvegarde valide en JSON mais incomplète.** `_save_problem()` contrôle champs et types (grilles, argent, heure, bâtiments, finances, caméra) AVANT d'effacer la ville ; sinon message et ville conservée.
- Test du générateur d'accidents fiabilisé (`dispatch.acc_tries` compte les tentatives, y compris celles sans voiture sur une rue).
- Tests : nouveau `outils/tests/test_etat.gd` 11/11 ; `test_phase45` 29/29 ; `test_compat` (ancienne sauvegarde) OK. Non relancés : test_run, test_audit, test_input, test_ui, test_menages, test_phase2/3/3b.
