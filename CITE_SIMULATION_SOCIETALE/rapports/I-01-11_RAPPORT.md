# I-01-11 — Sauvegarde automatique et fenêtre réduite (P7-D2, P7-D6)

Rédigé le 12 décembre 2026. Intervention faite, **validée le 12 déc. 2026 par le propriétaire** (« Validé, fais l'archive L1 »), avec la décision D-7 A. Sa validation vaut validation du lot L1 (rapport de lot `L1_RAPPORT_DE_LOT.md`).

## 1. État initial et point de restauration

- I-01-10 validée (« Validé, lance I-01-11 »), étiquette `I-01-10`.
- Point de restauration : `avant-I-01-11`, sur le même commit (aaa9bbb).

## 2. Audit (lecture seule)

**Sauvegarde automatique.**
- Il n'y en avait aucune. Le bouton « Quitter » du menu principal prévenait : « La partie en cours n'est pas sauvegardée automatiquement en quittant ».
- La fermeture de la fenêtre n'était pas interceptée : aucune fonction `_notification` dans le projet.
- `_save(slot)` termine d'abord la journée en cours (`_clock.flush()`), puis fait l'écriture sûre de I-01-08 (fichier `.tmp`, relecture, copie `.bak`, renommage) et enfin la vignette. Un appel de `_save` pendant une étape de l'horloge ne pourrait pas terminer la journée : l'horloge refuse d'être relancée depuis une étape. La sauvegarde de fin de mois ne doit donc pas être une étape de l'horloge.
- Au démarrage, le jeu génère une ville de fond pour le menu. Ce n'est pas une partie du joueur : la sauvegarder serait une erreur.
- Les scripts de test utilisent le même dossier de données que le jeu. Sur votre PC, un test qui joue une fin de mois aurait écrasé votre vraie sauvegarde automatique.

**Fenêtre réduite.**
- Aucune gestion de la réduction (constat de 07_02 §9.1).
- La limite d'images vient des paramètres (30, 60, 120 ou sans limite).
- La simulation suit le temps écoulé de l'image, borné à 0,1 s. Le trafic calcule dans son fil à 10 calculs par seconde, en temps réel, quelle que soit la cadence des images.
- Les piétons (`peds.gd`) sont un affichage : leur file d'attente est bornée. Les grues aussi.
- Le module de mesures (`diagnostics.gd`) a une qualité automatique qui baisse les réglages si le jeu passe sous 54 images par seconde environ (moyenne au-dessus de 18,5 ms). À 20 images par seconde, il aurait dégradé la qualité pour rien, et elle serait restée basse au retour.

## 3. Modifications

**`game_scene.gd` — sauvegarde automatique.**
- Deux fichiers en rotation : `ville_auto_a.json` et `ville_auto_b.json`. Dans le code, ce sont les identifiants internes 101 et 102 ; `_slot_path` les traduit. Ils ne correspondent jamais aux emplacements 1 à 3.
- Le plus ancien des deux est remplacé. Chaque fichier porte un numéro d'ordre dans son bloc « meta » (`auto`), ce qui reste juste même pour deux sauvegardes dans la même seconde. La plus récente est celle qui a le plus grand numéro.
- **Quand :**
  - à chaque fin de mois, dès que toutes les étapes du jour sont faites (`_autosave_tick`, appelé après l'horloge à chaque image), et jamais pendant une étape ;
  - à la fermeture de la fenêtre (`_notification`, demande de fermeture) ;
  - par le bouton « Quitter » du menu principal, qui ne passe pas par la fermeture de la fenêtre.
- **Seulement pour une partie du joueur :** après « Nouvelle partie » ou un chargement réussi. La ville du menu au démarrage n'est jamais sauvegardée, et un chargement ne déclenche pas de sauvegarde immédiate.
- Même écriture sûre que les emplacements (I-01-08), sans vignette. Un court message s'affiche : « Sauvegarde automatique faite ». En cas d'échec, le message dit que la précédente est conservée.
- **Sous un script de test :** la sauvegarde automatique est coupée, sauf si le test la demande (`autosave_in_tests`). Le test I-01-11 écrit dans `ville_testauto_*`, jamais dans vos fichiers.
- Les fichiers `.tmp` orphelins de ces sauvegardes sont supprimés au démarrage, comme ceux des emplacements (leur nom commence aussi par « ville »).

**`game_ui.gd`.**
- **Paramètres › Jeu :** option « Sauvegarde automatique » (Oui par défaut, « chaque mois, en quittant »).
- **Écran « Charger une partie » :** une ligne « Sauvegarde automatique » sous les trois cartes, avec le nom, la carte, la population, la date et un bouton « Charger ». Elle n'apparaît pas dans l'écran « Sauvegarder » : le joueur n'écrit jamais dedans. Elle n'a ni vignette ni bouton de suppression.
- **« Continuer » :** il tient compte de la sauvegarde automatique quand c'est la plus récente. Exemple : vous sauvegardez dans l'emplacement 2, jouez encore, puis quittez ; « Continuer » reprend la sauvegarde automatique, qui a la partie la plus avancée. C'est un choix de ma part, dans l'esprit de P7-D2 : vous pouvez le refuser.
- **Bouton « Quitter » :** le texte dit maintenant « La partie en cours sera enregistrée dans la sauvegarde automatique, pas dans vos emplacements ». L'ancien texte revient si l'option est coupée.

**`game_scene.gd` — fenêtre réduite.**
- **Détection :** l'état de la fenêtre est relu deux fois par seconde, et tout de suite quand le jeu gagne ou perd le focus.
- **Fenêtre réduite :**
  - 20 images par seconde au plus [PI] ;
  - rendu coupé (`RenderingServer.render_loop_enabled`) et 3D désactivée (`disable_3d`, voir §4 : des dessins forcés passaient outre la coupure du rendu) ;
  - voitures non dessinées (`render_vehicles`), piétons arrêtés et masqués, grues non mises à jour ;
  - mesures et qualité automatique suspendues.
- La simulation continue à la même vitesse.
- **Au retour :** la limite d'images d'avant est remise, ainsi que le reste. Les mesures repartent de zéro.
- **Pour les tests :** `min_forced` impose l'état. L'écran virtuel des tests n'a pas de gestionnaire de fenêtres, donc pas de vraie réduction possible.

**`diagnostics.gd`.** Ajout de `suspend(on)`.

**Non modifié.** `sim_clock.gd`, prévu dans la fiche, n'a pas eu besoin de l'être : la fin de mois se détecte par le changement du repère `_month_index`, sans nouvelle étape d'horloge. L'ordre des étapes, vérifié par les tests I-01-02 à I-01-05, reste donc le même.

**Nouveaux outils.**
- `outils/tests/test_i0111.gd` (T-SAV-15).
- `outils/tests/test_i0111_fenetre.gd` (T-PERF-07).
- `outils/mesure_fenetre.ps1` : la mesure à faire sur votre PC.

## 4. Tests exécutés

**`test_i0111` (T-SAV-15) : 25/25.**
- Coupée sous un script de test tant que le test ne la demande pas.
- Rien d'écrit juste après un chargement.
- Trois fins de mois : `auto_a`, puis `auto_b`, puis `auto_a`, chaque fois sans toucher l'autre fichier.
- Fichier relu : format 11, empreinte juste, tous les bâtiments, pas de vignette.
- Échec d'écriture simulé (disque plein) : rien n'est compté et la précédente reste intacte.
- Option coupée : rien n'est écrit ; le texte de « Quitter » change.
- Fermeture de la fenêtre : écriture immédiate dans le plus ancien des deux fichiers.
- **Emplacements 1 à 4 (fichiers, copies `.bak`, vignettes) et vraie sauvegarde automatique : empreintes et dates inchangées.**
- Écran de chargement : la ligne est présente ; écran d'enregistrement : elle est absente.
- Chargement depuis la sauvegarde automatique : même jour, même mois, mêmes bâtiments, même solde, mêmes personnes.
- **La sauvegarde automatique ne change pas la simulation.** Même ville, 70 jours (deux fins de mois) avec et sans elle : état écrit identique, 402 557 caractères.
- `.tmp` orphelin d'une sauvegarde automatique supprimé.
- **Mise au point du test :** le premier passage donnait 24/25. Le test lisait l'écran « Sauvegarder » à l'image même où l'écran « Charger » était remplacé ; l'ancien contenu n'était pas encore libéré (`queue_free`). Le test attend maintenant deux images. Le jeu n'est pas en cause.
- **Contre-épreuve :** rotation cassée (toujours `auto_a`) et sauvegarde dès le chargement → 9 échecs. Code remis, vérifié identique.

**`test_i0111_fenetre` (T-PERF-07), sans affichage : 8/8.**
- Ville de test de 4 217 habitants, vitesse × 1. Neuf journées de jeu entières, en alternance : 5 au premier plan (60 images par seconde au plus), 4 réduites.
- Réglages réduits puis rétablis comme prévu ; qualité automatique non touchée ; 20,0 images par seconde mesurées fenêtre réduite.
- **Même vitesse de jeu :** × 1,000 dans les deux cas.
- **Congestion du jour** (part des voitures à l'arrêt, moyenne de la journée) :
  - fenêtre réduite : moyenne 10,19 % (journées de 6,25 à 17,25 %) ;
  - premier plan : moyenne 10,07 % (journées de 7,01 à 17,60 %) ;
  - **écart +1,2 %**, dans les ± 10 %.
- **Vitesse moyenne des voitures :** +4,7 % fenêtre réduite (mesure seulement, sans critère).
- **Méthode :** un premier essai comparait une seule journée réduite à deux journées au premier plan. Il donnait −10,7 % (échec de justesse). Mais entre les deux journées au premier plan, l'écart était déjà de −28 %. Le trafic tourne en temps réel et n'est pas déterministe : d'une journée à l'autre, sa congestion varie bien plus que la tolérance. Une journée isolée ne permet donc pas de juger. Le test compare maintenant des moyennes sur plusieurs journées. Le critère (± 10 %) n'a pas changé ; seule la méthode de mesure a changé. Les deux journaux sont conservés : `fenetre_3_journees.log` et `fenetre_9_journees.log`. Je signale ce changement de méthode pour que vous puissiez le refuser.
- **Charge du processeur sans rendu, notée sans critère :** de 15,8 à 19,1 % d'un cœur au premier plan, contre 11,1 à 11,8 % réduite, soit environ −30 %. Sans affichage, il n'y a pas de rendu à couper : le gain vient seulement des images en moins.

**`test_i0111_fenetre`, sous écran virtuel : défaut trouvé, corrigé, puis 7/7.**
- Ici, le rendu est logiciel (pas de carte graphique), à environ 1 image par seconde pour cette ville. Au premier plan, le jeu occupe alors 3,6 cœurs. À 1 image par seconde, le temps de jeu avance à × 0,1, car le pas de temps est borné à 0,1 s ; c'est pourquoi la congestion se mesure sans affichage.
- **Défaut, dans la série :** charge −48 % seulement (critère : −50 %). Surtout, fenêtre réduite, le jeu ne tenait que 10,9 images par seconde au lieu de 20, et le temps de jeu ralentissait à × 0,55. Sur votre PC, la simulation aurait pu ralentir fenêtre réduite.
- **Recherche** (sondes hors du projet, journaux dans `journaux_I-01-11/sonde_dessins_forces/`) :
  - fenêtre réduite, les 4 fils du rendu logiciel travaillaient encore à 55 % chacun ;
  - la boucle de rendu était bien coupée, mais des images complètes étaient quand même dessinées : 5 en 15 s, par paires, toutes les 40 images. Quelque chose force ces dessins (`force_draw`) ;
  - Godot seul, sans la scène du jeu, n'en fait aucun (0 dessin en 218 images) ;
  - aucun script du jeu n'appelle `force_draw`. La bibliothèque du module de terrain (Terrain3D) contient cet appel, mais n'a pas de symboles : je n'ai pas pu confirmer que c'est elle. **Source non identifiée.**
- **Correction :** la 3D de la fenêtre est désactivée fenêtre réduite (`get_viewport().disable_3d`), puis rétablie au retour. Les dessins forcés ne coûtent alors presque plus rien, quelle que soit leur source. C'est dans la décision P7-D6 (« rendu coupé »).
- **Après la correction :** 7/7. Fenêtre réduite, 20,0 images par seconde, temps de jeu × 0,999, charge 14,0 % d'un cœur contre 365 % au premier plan (−96 %). Chiffre indicatif, car le rendu est logiciel ; le critère se juge sur votre PC.

**Tests existants :** `test_i0108` 35/35 avec le nouveau code, avant la série.

## 5. Série complète

Tests lancés un à un (journaux : `journaux_I-01-11/serie/`), sur le code d'avant la correction de la 3D.

**Tous verts :**
- socle 15/15, i0101 10/10, i0102 15/15, i0103 15/15, i0104 17/17, i0107 9/9 ;
- i0105 22/22, i0106 23/23, i0108 35/35, i0109 20/20, i0110 8/8, **i0111 25/25** ;
- `test_etat` RÉUSSI, `test_run` et `test_compat` FIN ;
- ménages 20/20, phase 2 18/18, **phase 3 19/19** (l'échec intermittent vu en I-01-10 n'est pas revenu), phase 3b 26/26, phases 4-5 29/29 ;
- `test_audit` : `_end_of_day` 20,0 ms, `_end_of_month` 3,3 ms ;
- T-INT-09 sans image : IDENTIQUES ;
- **`test_input` 38/38 du premier coup** ;
- `test_i0111_fenetre` sans affichage 8/8 (congestion −6,3 % sur 9 journées ; le passage précédent donnait +1,2 %) ;
- contrôle du code : 10 règles, 0 échec.

**Un échec :** `test_i0111_fenetre` sous écran virtuel. C'est le défaut décrit en §4, corrigé ensuite.

**Après la correction** (journaux : `journaux_I-01-11/apres_correctif/`), les tests qui passent par la fenêtre réduite ont été relancés, avec `test_ui`, `test_ui_rapide` et le contrôle du code. Résultats :
- `test_i0111_fenetre` sous écran virtuel : 7/7 (§4) ;
- `test_i0111` : 25/25 ;
- `test_ui` : 264 boutons, aucun sans action (261 à la révision 17 ; les nouveaux viennent de l'option et de la ligne « Sauvegarde automatique »). Les captures ne se font pas sans affichage, comme à la révision 17 ;
- `test_ui_rapide` : terminé sans verdict, captures impossibles sans affichage, comme à la révision 17 ;
- contrôle du code : 10 règles, 0 échec ;
- **`test_i0111_fenetre` sans affichage : 7/8.** Le contrôle de congestion échoue : +19,4 % (fenêtre réduite 8,49 %, premier plan 7,11 %). Une seule journée réduite à 11,2 % tire la moyenne. Ce passage n'a rien à voir avec la 3D : sans affichage, elle ne change rien, et aucun calcul de la simulation ne lit la caméra (seule la poussière des chantiers le fait, pour l'affichage). Voir §6 bis.

**Plantage connu, hors série.** Une sonde a planté juste après le démarrage, avec le même message que les plantages de `test_input` en Flânerie : `propagate_notification()` appelé depuis un autre fil, puis signal 11. C'est la 5e fois, et la première hors Flânerie : le défaut ne tient donc pas à la Flânerie. Il existait avant I-01-11. Journal : `sonde_dessins_forces/plantage_demarrage.log`.

## 6. Critères d'acceptation

- **Emplacements du joueur jamais écrasés : atteint.** Empreintes des emplacements 1 à 4 et de la vraie sauvegarde automatique inchangées. Les fichiers automatiques ont leurs propres noms.
- **Charge du processeur au moins 50 % plus basse fenêtre réduite [PI] : à confirmer sur votre PC.** Ici, en rendu logiciel, −96 % après la correction (indicatif). Le chiffre qui compte dépend de votre carte graphique : réserve 4 de I-00-02, procédure ci-dessous.
- **Trafic inchangé fenêtre réduite (T-PERF-07, jugé selon la décision D-7 A) : atteint.** Même cadence (9,997 contre 10,000 calculs par seconde, −0,03 %) et même pas (0,1000 s, −0,02 %) sur 9 journées (§6 bis).

## 6 bis. Le critère de congestion ne peut pas être jugé de façon fiable par journées

**Trois passages de 9 journées chacun** (5 au premier plan, 4 réduites, en alternance), sur la même ville :
- 1er passage : +1,2 % ;
- 2e passage (série) : −6,3 % ;
- 3e passage (après correction) : +19,4 %.

En regroupant les 27 journées : 8,54 % de voitures à l'arrêt fenêtre réduite contre 8,19 % au premier plan, soit +4,2 %.

**La raison :** d'une journée à l'autre, la part des voitures à l'arrêt varie de 6 à 18 % sur la même ville, au premier plan comme fenêtre réduite. Le trafic tourne en temps réel et n'est pas déterministe. Avec 4 ou 5 journées de chaque côté, la moyenne bouge souvent de plus de 10 % : le test échouerait au hasard.

**Le risque visé par le critère ne se produit pas.** 07_02 §9.1 craignait qu'« à 20 images par seconde, le pas du trafic grandisse ». Mesure (`journaux_I-01-11/pas_trafic/`), 30 s dans chaque état :
- au premier plan, à 60 images par seconde : 9,99 calculs du trafic par seconde, pas de 0,100 s, aucun calcul en retard ;
- fenêtre réduite, à 20 images par seconde : 9,97 calculs par seconde, pas de 0,100 s, aucun en retard ;
- de nouveau au premier plan : 10,00 calculs par seconde, pas de 0,100 s.

Le trafic garde sa propre cadence de 10 calculs par seconde en temps réel, quelle que soit la cadence des images. C'était déjà écrit dans le code (`city_sim.gd`, `tick_rate`) ; c'est maintenant mesuré. La vitesse de jeu reste aussi à × 1,000 (les trois passages).

**Décision D-7 : option A retenue par vous** (« je prend tes recomandation », 12 déc.), avec les deux confirmations (« Continuer » et 3D désactivée fenêtre réduite).

Changement du test `test_i0111_fenetre`, fait avec votre accord :
- chaque période mesure la cadence du trafic (calculs par seconde) et son pas moyen ;
- deux contrôles remplacent celui de la congestion : même cadence et même pas qu'au premier plan, à ± 1 %, sur les 9 journées en alternance ;
- la congestion moyenne reste affichée, sans verdict ;
- 07_02 (§9.1 et tableau des tests) porte une note sur cette décision, sans changer le texte d'origine.

**Passage du test modifié, sans affichage : 9/9** (`journaux_I-01-11/decision_D7/`) :
- 9 journées : 10,00 calculs par seconde et pas de 0,100 s dans chaque journée, aucun calcul en retard ;
- moyennes : 9,997 calculs par seconde fenêtre réduite contre 10,000 au premier plan (−0,03 %), pas 0,1000 s des deux côtés (−0,02 %) ;
- vitesse de jeu × 1,000 ; 20,0 images par seconde fenêtre réduite ;
- congestion notée : 8,72 % fenêtre réduite contre 9,91 % au premier plan, soit −12,1 %. L'ancien contrôle aurait donc encore échoué, cette fois dans l'autre sens. Sur les 36 journées des quatre passages, la congestion ne montre aucun sens constant.

**Contre-épreuve** (copie du test hors du projet, 3 journées) : trafic imposé à 9 calculs par seconde fenêtre réduite → 2 échecs, cadence −10,05 % et pas +11,16 %. Les autres contrôles restent verts. Le test repère donc un trafic qui ralentirait fenêtre réduite. Le code du jeu n'a pas été touché.

## 7. Mesure à faire sur votre PC (réserve 4 de I-00-02)

Dans PowerShell, depuis le dossier du projet :

`powershell -ExecutionPolicy Bypass -File outils\mesure_fenetre.ps1 -Godot "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"`

Le chemin est un exemple : mettez celui de votre version console de Godot.

1. Le script lance CITÉ.
2. Chargez une partie, laissez-la à × 1, fenêtre au premier plan, puis appuyez sur Entrée dans PowerShell.
3. Le script mesure la charge du processeur pendant 60 s. Ne touchez à rien.
4. Réduisez la fenêtre du jeu, puis appuyez sur Entrée : il mesure de nouveau pendant 60 s.
5. Il affiche les deux charges et la baisse en %. Il dit aussi si le jeu a détecté la réduction : ligne « Fenêtre réduite » de son journal.

Envoyez-moi ensuite `outils\mesure_fenetre.txt` et `outils\mesure_fenetre_jeu.txt`. Je masquerai le nom d'utilisateur Windows s'il y figure.

Ce script n'a pas pu être essayé ici : il n'y a pas de PowerShell sur cette machine.

Ce qui reste à vérifier sous Windows : Godot 4.7 met-il bien la fenêtre en mode « réduite » ? Sous Windows, quand la fenêtre est réduite, Godot saute peut-être déjà le dessin, mais sans limite d'images il peut tourner à vide sur un cœur entier (DÉDUIT, non vérifié).

## 8. Points ouverts

- Mesure Windows de la fenêtre réduite (§7).
- Source des dessins forcés (`force_draw`) non identifiée, probablement le module de terrain. Fenêtre réduite, elle ne coûte plus rien, mais au premier plan elle ajoute peut-être des images en trop. À examiner avec les mesures de rendu (risque R4).
- Plantage intermittent (`propagate_notification()` depuis un autre fil, signal 11) : 5 fois, dont une hors Flânerie (§5).
- « Continuer » reprend la sauvegarde automatique si elle est la plus récente (§3) : confirmé par vous le 12 déc.
- « Quitter vers le menu principal », dans le menu pause, ne déclenche pas de sauvegarde automatique, car P7-D2 ne le prévoit pas. Le texte de confirmation prévient toujours que ce qui n'est pas sauvegardé sera perdu.
- La congestion du trafic varie beaucoup d'une journée à l'autre (de 6 à 18 % de voitures à l'arrêt sur la même ville). C'est une donnée utile pour le lot L6 (mobilité).
