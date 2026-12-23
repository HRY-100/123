# CITÉ — Registre des données

Révision 7 du 5 décembre 2026 (sol Terrain3D : nœud et cartes recalculés à chaque chargement, aucune donnée sauvegardée nouvelle). Révision 6 (phases 4 et 5 : éclairage public, délinquance par quartier, secours avec délai et résultat, déchets et eaux usées en réseaux, sauvegarde version 10). Révision 5 (phase 3b : sens uniques, ronds-points, voyageurs des bus, deux-roues et taxis, véhicules de secours, sauvegarde version 9). Révision 4 : phase 3a. Révision 3 : phase 2. Révision 2 : phase 1. Ce registre décrit le code tel qu'il est.

Pour chaque donnée du jeu, il indique :
- sa **source** : qui la crée ou la calcule ;
- son **propriétaire** : le script qui a le droit de l'écrire ;
- sa **fréquence** de mise à jour ;
- sa **sauvegarde**.

Les fichiers sont dans `user://`, soit `%APPDATA%\Godot\app_userdata\CITE\` sous Windows.

## 1. Fichiers

| Fichier | Contenu | Écrit par | Quand |
| --- | --- | --- | --- |
| `ville_1.json` … `ville_N.json` | Sauvegarde d'une ville (format JSON, **version 10** ; lit les versions 1 à 9) | `game_scene.gd` `_save()` | Sur demande du joueur |
| `ville_N.png` | Vignette de l'emplacement | `game_scene.gd` `_save_thumb()` | Avec chaque sauvegarde |
| `ville.json` | Ancienne sauvegarde unique, lue comme emplacement 1 si `ville_1.json` manque | (plus écrit) | — |
| `parametres.cfg` | Réglages du joueur, section `[jeu]` : affichage, graphismes, jeu, son | `game_ui.gd` `_set_setting()` | À chaque changement de réglage |
| `quality.cfg` | Préréglage de qualité graphique | `quality_settings.gd` `_save()` | Quand le préréglage change |
| `endurance.csv` | Mesures minute par minute du test d'endurance | `diagnostics.gd` | Pendant le test (menu pause > Outils de test) |
| `bench/*.csv` | Résultats des bancs d'essai | `perf_logger.gd`, `sim_benchmark.gd` | Pendant un banc d'essai |
| `gtest/*.png` | Captures de `test_ui.gd` | Tests seulement | Pendant les tests |

## 2. Données sauvegardées (`ville_N.json`, version 10)

| Clé | Donnée | Propriétaire | Mise à jour en jeu | Au chargement |
| --- | --- | --- | --- | --- |
| `version` | Version du format (`SAVE_VERSION` = 10) | `city_data.gd` | — | Lue : une sauvegarde d'une version plus récente est refusée avec un message |
| `people` | **Nouveau (6)** : agents individuels (logement, âge, emploi, heure de départ, ménage) et ménages (logement, profil), en tableaux base64. **Version 8 :** `people.work`, rang de l'employeur ou de l'école de chaque agent (−1 sinon), entiers 32 bits en base64 | `citizens.gd` `save_data()` | Employeur : à l'embauche, au licenciement, quand une entreprise réduit ses effectifs ; école : à l'arrivée de l'enfant | Rechargés à l'identique par `load_data()`. Absents (version 5) ou incohérents : agents recréés d'après la population, comme avant. Sans `work` (version 7 ou moins) : employeurs et écoles redonnés au fil du jeu (300 agents par image) |
| `name`, `date` | Nom de la ville, date réelle de sauvegarde | `game_scene.gd` | Création de la partie / sauvegarde | Lus |
| `map`, `seed` | Type de carte et graine du terrain | `city_terrain.gd` | Création de la partie | Terrain régénéré seulement s'ils diffèrent de la carte en cours |
| `road` | Grille des routes, N×N octets (base64) | `city_build.gd` | Tracé et démolition | Lue, puis réseaux recalculés |
| `zone` | Grille des zones, N×N octets | `city_build.gd` | Zonage | Lue |
| `oneway` | **Version 9 :** sens unique de chaque case, N×N octets (base64) : 0 double sens, sinon 1 + direction permise (0 +x, 1 +z, 2 −x, 3 −z). Rues hors carrefours seulement | `city_build.gd` `_apply_oneway()` | Outil Route > Sens unique ; retiré si la route est effacée ou devient un carrefour (`_clean_road_rules()`) ; Annuler | Absente (version 8 ou moins) : double sens partout. Règles impossibles retirées |
| `rbt` | **Version 9 :** rond-point sur la case, N×N octets (base64) : 1 = rond-point | `city_build.gd` `_toggle_roundabout()` | Outil Route > Rond-point ; retiré si le carrefour disparaît ; Annuler | Absente : aucun rond-point |
| `zdens` | Densité de zone par case, N×N octets | `city_build.gd` | Zonage | Absente : densité « Ville » partout |
| `buildings` | Bâtiments : type, position, taille, étages, hauteur, façade, couleur, niveau, déclin (`bad`), feu, chantier (`bu`, `b0`), densité, rénovation, amélioration en cours (`up`), **satisfaction (`st`, version 6)** ; **version 7 :** entreprise des bâtiments d'emploi (`et` type, `ea` activité 0,4–1, `ec` trésorerie en €) et logement social (`soc`) | `city_build.gd`, `city_life.gd` ; `et`/`ea`/`ec` : `economy.gd` ; `soc` : `city_life.gd` `_toggle_social()` | Croissance (pas de temps de jeu), chantiers (chaque image), incendies et déclin (chaque jour et chaque mois) ; entreprises : chaque jour de jeu ; `soc` : bouton de la fiche | Lus. Satisfaction reprise de `st` (0,5 pour une version 5) ; électricité, eau et route d'accès recalculées. Sans `et` (version 6 ou moins) : une entreprise est créée au premier jour (type tiré au sort, activité 80 %, trésorerie d'un demi-mois de charges) |
| `money` | Trésorerie | `city_life.gd` | Chaque jour de jeu (1/30 du bilan mensuel), constructions, emprunts | Lue |
| `time` | Temps de jeu écoulé, en secondes | `game_scene.gd` | Chaque image | Lu. L'heure du jour et le jour en découlent |
| `month` | Numéro du mois | `city_life.gd` `_end_of_month()` | Chaque mois | Lu |
| `tax` | Impôts par type de zone (0–20 %) | `city_life.gd` `_change_tax()` | Gestion > Budget | Lus si présents |
| `budget` | Budget de chaque service (50–150 %). **Version 10 :** clés 25 (Décharge), 26 (Incinérateur), 27 (Station d'épuration) et 30 (Éclairage public) | `city_life.gd` `_change_budget()` | Gestion > Budget | Tous les budgets remis à 100 %, puis ceux de la sauvegarde lus (clés JSON converties en entiers). Clés absentes : 100 % |
| `grace` | **Version 10 :** jour de jeu où finit la période sans pénalité des réseaux de déchets et d'eaux usées | `game_scene.gd` (`_net_grace`) | Fixée à la création de la ville (jour 0 + 30) | Absente (version 9 ou moins) : jour chargé + 30 |
| `dispatch` | **Version 10 :** résultats des secours depuis le début (`totals`) et ceux de la veille (`last`) : nombre d'incidents, délais, sauvés, endommagés, perdus, soignés, hospitalisés, états graves, accidents dégagés, interpellations, butins, patrouilles | `dispatch.gd` `save_data()` | À chaque issue d'incident ; `last` chaque jour | Lus par `load_data()` ; absents : zéro. Les incidents en cours ne sont pas sauvegardés |
| `loans` | Emprunts `[mois restants, mensualité]` | `city_life.gd` `_take_loan()` | Emprunt ; décompte chaque mois | Lus |
| `milestone` | Palier atteint | `city_life.gd` | Quand la population franchit un seuil | Lu, verrous des outils recalculés |
| `pop` | Population affichée | `city_life.gd` `_compute_stats()` | Toutes les 0,5 s réelles | Sert à la fiche de l'emplacement. **Recalculée** au chargement |
| `residents` | Habitants réels (les logements se remplissent peu à peu) | `city_life.gd` `_advance_city()` | Chaque image (arrivées et départs) | Lu. Absent (ancienne sauvegarde) : logements considérés pleins |
| `homeless` | Personnes sans logement | `city_life.gd` | Chaque mois (précarité) | Lu |
| `mood` | Humeur générale (décisions, fêtes), s'estompe | `missions.gd`, `city_life.gd` | Décisions ; chaque mois | Lue |
| `contracts` | Contrats en cours `[mois restants, montant, libellé]` | `missions.gd`, `city_life.gd` | Décisions ; chaque mois | Lus |
| `dbonus` | Demande ajoutée par les décisions, par zone | `missions.gd` | Décisions | Lue |
| `missions` | Missions, journal, prochaines échéances, compteur de réussites | `missions.gd` `save_data()` | Chaque jour de jeu | Lues par `load_data()` |
| `gestion` | Historique quotidien des 10 indicateurs de Gestion (8 avant la version 7 : les 2 nouveaux repartent de zéro) | `gestion.gd` `save_data()` | Chaque jour de jeu | Lu par `load_data()` |
| `lines` | Lignes de bus : arrêts et couleur | `fleet.gd` `save_data()` | Édition des lignes | Lues, puis flotte reconstruite |
| `weather` | État de la météo (0–2) | `weather.gd` | Changements de météo | Lu |
| `camera` | Cible, distance et angle de la caméra | `game_scene.gd` | Chaque image | Lus |

## 3. Données recalculées (non sauvegardées)

Au chargement, `_load()` appelle à la suite :
- `_on_roads_changed()` ;
- `_compute_effects()` ;
- `_compute_stats()` ;
- `_update_street()` ;
- `_place_camps()`.

| Donnée | Propriétaire | Fréquence en jeu |
| --- | --- | --- |
| Couvertures des services par case (`_cov`, 5 cartes) et charge des services | `city_life.gd` `_fx_coverage()` | Effets de la ville : une étape par image, un cycle complet par seconde réelle (8 étapes) |
| Électricité et eau de chaque bâtiment | `_fx_networks()` | Idem |
| Valeur foncière (`_land`), criminalité (`_crime`). **Phase 4 :** délinquance moyenne par quartier (`_q_crime`, 64 quartiers de 8 × 8 cases), chômage par quartier (`_q_unemp`) | `_fx_land()`, `_fx_quarter_unemp()` | Idem |
| **Phase 4 :** éclairage de chaque case de route (`_lit` : 0 ou budget « Éclairage public »), lumière reçue par chaque case (`_cell_light`), part des rues éclairées (`_lit_share`) | `city_life.gd` `_fx_lighting()` (avec les réseaux) | Idem ; `_cell_light` recalculée seulement quand les rues éclairées ou le budget changent. Lampadaires redessinés si l'ensemble des rues éclairées change |
| **Phase 4 :** apaisement par quartier (`_q_relief`, au plus 0,15) | `dispatch.gd` `_relief()` | À chaque interpellation (+ 0,08) et patrouille (+ 0,03) ; − 15 % par jour. **Non sauvegardé** : zéro au chargement |
| **Phase 5 :** collecte des déchets (`b.waste`) et raccordement aux eaux usées (`b.sewer`) de chaque bâtiment, capacité et usage par réseau (`_waste_cap`, `_waste_use`, `_sewage_cap`, `_sewage_use`) | `_fx_networks()` | Idem |
| **Phase 4 :** incidents en cours (type, case, bâtiment, heure, véhicule envoyé), compteurs du jour | `dispatch.gd` | Toutes les 0,5 s de jeu. **Non sauvegardés** |
| Trajets, clientèle des commerces | `_fx_trips()` | Idem |
| Satisfaction de chaque logement (`b.sat`) et moral moyen (`_avg_sat`) | `_fx_sat()` | Idem |
| Lumières des fenêtres | `_refresh_window_lights()` | Idem |
| Population, emplois, chômage, postes vacants, logements, nourriture, scolarité, desserte | `city_life.gd` `_compute_stats()` | Toutes les 0,5 s réelles |
| Bilan financier (recettes, entretien, commerce, dotation, contrats, emprunts) | `city_life.gd` `_monthly_flows()` | Chaque jour de jeu |
| Incendies et événements | `_monthly_events()` | Chaque jour de jeu (au 1/30) |
| Déclin des bâtiments, précarité, faillite | `_end_of_month()`, `_monthly_precarity()` | Chaque mois |
| Ménages et agents (jusqu'à `INDIV_MAX` = 10 000) | `citizens.gd`, `households.gd` | Arrivées et départs par ménage entier, à chaque image (au plus 60 ménages) ; emplois du temps : 1/8 des agents par image. Sauvegardés (version 6) |
| Revenus des ménages et statistiques (profils, médiane, revenu faible) | `households.gd` `compute()` | Chaque jour de jeu (≈ 1,7 ms pour 4 000 agents) et au chargement |
| **Phase 2 :** loyer de chaque ménage, taux d'effort (loyer ÷ revenu), loyer et effort médians, part au-delà de 33 %, ménages en logement social et aide de la ville | `households.gd` `compute()`, `rent_for()` | Chaque jour de jeu (avec les revenus). Loyer = 1 100 € × (0,7 + 0,15 × personnes) × (0,6 + 0,9 × valeur foncière) × génération (Ancien 0,8, Récent 1, Nouvelle 1,35) × 0,5 en logement social |
| **Phase 2 :** déménagements et départs | `citizens.gd` `_daily_moves()`, `consider_move()`, `evict()` | Chaque jour, 1/30 des ménages font leurs comptes : au-delà de 40 % d'effort, ils cherchent moins cher (social d'abord s'ils y ont droit) ; sans solution et au-delà de 60 %, une chance sur deux de quitter la ville. Un immeuble évacué reloge ses ménages quand c'est possible. Les arrivants choisissent un loyer sous 40 % (sinon 54 %) de leur revenu estimé |
| **Phase 2 :** comptes des entreprises (`er` chiffre d'affaires, `ek` charges, `ew` employés, en montants mensuels), statistiques (nombre, en difficulté, par type) | `economy.gd` `on_day()`, `accounts()` | Chaque jour de jeu, une image après la fin de journée (≈ 5 ms pour 480 entreprises). Postes ouverts = capacité × réseaux × activité × (1 − postes vacants). Faillite sous −0,5 mois de charges : événement, bâtiment dégradé d'un cran, repreneur |
| **Phase 2 :** événements (dernières entrées, compteurs par semaine, mois et total) | `events.gd` `post()` | À chaque événement. Bilan « La semaine en ville » dans le Quotidien tous les 7 jours. Fin de mois et faillites du même jour : regroupés en une ligne par type. **Non sauvegardés** : la liste et les compteurs repartent de zéro au chargement |
| Habitants en groupes (au-delà de 10 000) : nombre, actifs, employés, répartition par immeuble | `citizens.gd` | Nombre : chaque image (population − agents). Répartition : chaque jour et quand les bâtiments changent. Non sauvegardés : déduits de `residents` |
| Voitures et piétons | `city_sim.gd`, `peds.gd` | Chaque image, d'après les habitants dehors (agents, étendus aux groupes) |
| **Phase 3a :** graphe routier et distances (champs de parcours en largeur, cache de 900) | `routes.gd` | Graphe reconstruit quand les routes changent (cache vidé) ; au plus 4 nouveaux champs par image, à la demande |
| **Phase 3a :** destinations (employeurs et postes, écoles et places, commerces, loisirs, parkings publics) | `citizens.gd` `_scan_dest()` | Chaque jour (une image après la fin de journée) et quand le nombre de bâtiments change. Postes = capacité × emplacement × activité ; places d'école = capacité × niveau × budget |
| **Phase 3a :** durée du trajet de chaque agent (`_cmin`) et moyenne par logement (`home_commute`) | `citizens.gd` `_refresh_cmin()`, `_check_work()` | Recalculées 300 agents par image après un changement de routes ou un déménagement ; moyennes chaque jour. Remplacent le calcul par rayon dans la fiche et « Trajet moyen » |
| **Phase 3a :** places de stationnement occupées par bâtiment (`_park_n`), place de chaque agent | `citizens.gd` `_reserve_park()`, `_release_park()` | À chaque arrivée en voiture (prise) et chaque retour (rendue). **Non sauvegardées** : les voitures sont toutes rentrées au chargement. Capacité recalculée (`park_cap`) |
| **Phase 3a :** trajets de la veille par motif et par mode (`trips_last`), stationnement de la veille (`park_last` : arrivées, en parking public, sans place), part sans place par bâtiment (`b.pfail`) | `citizens.gd` `_emit()`, `_check_work()` | Comptés à chaque départ, bilan chaque jour. `b.pfail` entre dans la satisfaction de l'entreprise (−0,15 × part) |
| **Phase 3a :** voitures du mode trajets (destination, motif, recherche, attente), file des trajets, type de chaque carrefour (feux, stop, priorité à droite), occupation des carrefours | `city_sim.gd` | Sur le thread de simulation, chaque pas. File : trajets les plus récents, au plus 8 fois le nombre de voitures en route. Carrefours : recalculés quand les routes changent |
| **Phase 3b :** graphe routier orienté (mouvements permis `_adj`, voisins physiques `_adjp`), distances vers une case par parcours inverse, itinéraires piétons sans tenir compte des sens uniques (cache de 200) | `routes.gd` | Reconstruit quand les routes ou les sens uniques changent |
| **Phase 3b :** mode de chaque trajet (pied, voiture, bus, deux-roues, taxi), habitants dehors par mode (`walkers`, `drivers`, `riders`, `cyclists`, `taxis`) | `citizens.gd` `_pick_mode()` | À chaque départ. Bus seulement si une ligne en service a un arrêt à 6 cases au plus du départ et de l'arrivée. Compteurs : chaque période |
| **Phase 3b :** voyageurs qui attendent à chaque arrêt (ligne, arrêt de descente, nombre, heure d'arrivée), voyageurs à bord de chaque bus, montées du jour et de la veille par ligne, abandons (plus d'une heure d'attente) | `fleet.gd` `add_passenger()`, `_serve_stop()`, `on_day()` | Arrivées à chaque départ en bus ; montées et descentes à chaque arrêt (80 places par bus) ; bilan chaque jour. **Non sauvegardés** : arrêts vides et bus vides au chargement |
| **Phase 3b, revu en phase 4 :** véhicules de secours (camions de pompiers, ambulances, police), carrefours tenus et tronçons où les voitures se rangent ; épaves d'accident (cases bloquées) ; bennes à ordures | `fleet.gd` `send_unit()`, `add_wreck()`, `_spawn_garbage()`, `city_sim.gd` `set_emergency()` | Départs décidés par `dispatch.gd` (au plus 40 véhicules de secours, véhicules limités par station) ; bennes toutes les 2 s (12 au plus). **Non sauvegardés** |
| **Phase 3b :** voie de chaque voiture sur les avenues et autoroutes (2 par sens), dépassements, voitures arrêtées pour les secours, carrefours en rond-point | `city_sim.gd` | Sur le thread de simulation, chaque pas |
| **Phase 3a :** piétons avec trajet (itinéraire, avancement), file de 300 trajets | `peds.gd` | Chaque image ; 6 nouveaux passants avec trajet par image au plus |
| Campements et nuisance (`_misery`) | `city_life.gd` `_place_camps()` | Chaque mois et au chargement |
| Lot occupé par case (`_lot`) | `city_build.gd` | À chaque construction ou démolition. Reconstruit au chargement |
| Liste d'annulation (`_undo`, 10 actions) | `city_build.gd` | À chaque action. **Vidée** au chargement |
| Écran Gestion : vues des indicateurs, « Pourquoi ? », alertes | `gestion.gd` | Écran ouvert : quand la ville change (signature temps, argent, bâtiments, population, mois), calculs mis en commun pour l'image |

## 4. Points d'attention

1. ~~La version n'est pas lue.~~ **Réglé (version 6)** : `version` est lue ; les versions 1 à 5 restent reconnues par l'absence de clés (`people`, `zdens`, `residents`, `tax`, `camera`…).
2. ~~Satisfaction remise à 0,5 au chargement.~~ **Réglé (version 6)** : la satisfaction de chaque bâtiment est enregistrée. Une sauvegarde 5 repart encore de 0,5.
3. **Charge des services fausse par moments.** Si les effets passent avant les statistiques, la charge est calculée sur la population précédente. L'effet est mineur et transitoire (voir l'audit, diagnostic du moral).
4. **Le tutoriel ne retient pas sa progression.** Il n'est écrit dans aucun fichier : relancé, il repart du début.
5. **La date de sauvegarde est la date réelle du PC**, pas la date du jeu. La date du jeu se déduit de `time`.
6. **Charge des services estimée.** Elle utilise la capacité des logements × le taux d'occupation de la ville, pas les habitants réels de chaque immeuble (tables cumulées de `city_life.gd`). La fiche bâtiment, les impôts et le chômage utilisent, eux, les vrais habitants (agents + groupes).
7. **Taille d'une sauvegarde.** Elle grossit avec le nombre de bâtiments : environ 240 octets par bâtiment en JSON (mesuré sur une sauvegarde de 40 bâtiments ; les grilles `road`, `zone` et `zdens` ajoutent une taille fixe). Les habitants ajoutent environ 19 octets par agent et 7 par ménage (14 et 5 octets bruts, encodés en base64) : environ 220 Ko à 10 000 agents.
8. **Événements non sauvegardés (version 7).** La liste des événements et les compteurs de la semaine repartent à zéro au chargement ; le premier bilan hebdomadaire après un chargement est donc partiel. Les articles du Quotidien, eux, sont sauvegardés avec `missions`.
9. **Montants de la phase 2** (loyers, salaires, chiffre d'affaires par employé, seuils d'effort) : réglages de conception calibrés sur la ville de test (`outils/tests/sonde_phase2.gd`), pas des données réelles.
10. **Retiré à la révision 1 :**
   - l'ancien panneau Budget (`_budget_panel`, `_budget_labels`, `_build_budget_panel`, `_budget_row`, `_toggle_budget`, `_update_budget_panel`), remplacé depuis longtemps par Gestion > Budget ;
   - `_cycle_view`, remplacé par le menu Vue et la touche V.

   Aucune donnée sauvegardée n'est touchée.
11. **Stationnement non sauvegardé (version 8).** Les places occupées repartent de zéro au chargement ; une voiture partie avant la sauvegarde rentre sans place réservée. C'est sans effet visible : aucune voiture garée n'est dessinée (choix du propriétaire).
12. **Réglages de la phase 3a** (places par poste et par case, rayon de 6 cases autour d'un parking public, 8 min de recherche, durées du stop et de la priorité à droite) : réglages de conception, pas des données réelles.
13. **Voyageurs et secours non sauvegardés (version 9).** Les voyageurs qui attendent, ceux qui sont à bord et les véhicules de secours en route repartent de zéro au chargement. Les montées de la veille aussi : le tableau des lignes de Gestion se remplit à la fin du premier jour.
14. **Réglages de la phase 3b** (80 places par bus, 6 cases de marche jusqu'à l'arrêt, renoncement au bout d'une heure, part des deux-roues et des taxis, 40 € par case de sens unique, 1 500 € le rond-point) : réglages de conception, pas des données réelles.
15. **Incidents non sauvegardés (version 10).** Les incidents en cours, les véhicules envoyés, les épaves et les bennes repartent de zéro au chargement ; un incendie en cours reste noté sur le bâtiment (`fire`) et redevient un incident.
16. **Réglages des phases 4 et 5** (seuils de délai en secondes de jeu, véhicules par station, formule de délinquance, 0,6 € par case éclairée, capacités 700 et 1 800, − 0,15 de moral par réseau manquant, 30 jours de grâce) : réglages de conception, pas des données réelles.
