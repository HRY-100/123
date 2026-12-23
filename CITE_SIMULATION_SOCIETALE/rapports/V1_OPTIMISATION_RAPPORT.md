# Version cite-baseline_v1.0-optimisation

Demande du propriétaire du 23 décembre 2026 : regrouper les lots A à E de l'analyse des ressources en une seule version.
Branche `optimisation`, posée sur `main` a2ed919 (point de restauration `avant-optimisation`). À valider sur le PC.

Les mesures viennent du conteneur (4 cœurs, rendu logiciel). Elles comparent l'ancienne et la nouvelle version ; ce ne sont pas les temps du PC.

## 1. Ce qui change

| Lot | Changement |
|---|---|
| A | Qualité graphique appliquée à un seul endroit (`diagnostics.gd`) : changer une option ne remet plus les effets coupés. Niveau gardé d'une ville et d'un lancement à l'autre. Niveau 7 (résolution 67 %, FSR). Réglages ajoutés : Reflets à l'écran, Lumière renvoyée, Ombre des angles, Résolution 3D. |
| A | 30 images par seconde au plus en pause, dans les menus et devant une planète immobile, après 1,5 s sans geste (`cadence.gd`). |
| B | Secours : bâtiments en feu et casernes relevés une fois par passage. Sondage : maisons des associations relevées une fois. |
| C | 36 images de la ville et 6 images de planètes compressées, avec versions réduites pour le lointain. |
| D | Économie en 8 étapes et ménages en 4, chacune sur son image. |
| E | Export sans les rapports, les aperçus, SunshineClouds2 ni PlantGenerator. SimpleGrass est arrêté quand le jeu démarre. Ces extensions restent dans l'éditeur. |

## 2. Défauts trouvés et corrigés en route

- Avec la limite de 60 images par seconde, la qualité automatique ne pouvait jamais remonter. Elle se fonde maintenant sur le temps réel de la carte et du processeur.
- Avec la limite de 30, elle descendait toujours au niveau le plus bas, pour rien.
- Le panneau Paramètres dépassait de l'écran depuis le lot 5+ (1 584 unités de haut pour 1 317 visibles en 1920 × 1080), bouton « Terminé » compris. Les réglages défilent maintenant.

## 3. Mesures

| Mesure | Avant | Après |
|---|---|---|
| Sondage politique, pointe | 287 ms | 28 ms |
| Économie, plus longue étape (ville pondérée, après 10 jours) | 34 ms | 17 ms |
| Ménages, plus longue étape (ville pondérée, après 10 jours) | 49 ms | 18 ms |
| Mémoire vidéo en ville (960 × 540) | 320 Mo | 262 Mo |
| Mémoire vidéo devant la Terre (960 × 540) | 424 Mo | 352 Mo |
| Paquet du jeu exporté | 224,5 Mo | 209,8 Mo |

La fin de mois (environ 40 ms, une fois par mois) n'a pas changé.

## 4. La simulation est-elle la même ?

- 35 jours, mêmes tirages : sauvegardes identiques à l'octet près entre les deux versions.
- 30 jours, ville pondérée (500 agents, 5 915 habitants) : identiques à l'octet près.
- `journal_30j` et `budget_62j` identiques ; 0 différence sur 9 600 points.
- En jeu, les étapes tombent sur plus d'images qu'avant : une partie jouée en direct n'est donc pas identique tirage par tirage, comme entre deux parties de la même version.

## 5. Aspect des images

Écart entre l'image d'origine et l'image compressée : 43 à 55 dB pour les couleurs (invisible à l'œil), 35 à 41 dB pour la rugosité.
`terre_masques.png` n'est pas compressée : ses données s'abîmaient (37,7 dB, écart de 156 sur 255).
Les toits et trottoirs scintillent moins de loin. **À confirmer à l'œil sur le PC.**

## 6. Tests

Série de 69 tests lancée le 23 décembre, puis relances sur l'ancienne et la nouvelle version pour les cas douteux.
Le panneau Paramètres a été corrigé après la série ; `test_optimisation` (24/24), `test_i0111` (25/25) et `test_run` ont été relancés avec lui.
Le centrage du panneau, ajouté en dernier, a seulement été vérifié par une mesure de sa position.

| Test en échec | Explication |
|---|---|
| `test_i0203`, `test_i0205`, `test_i0302` | Mêmes contrôles en échec sur l'ancienne version (T-DEM-09, T-DEM-13, §K, D-46, T-ECO-11). |
| `test_i0204c` (D-42) | Limite de vitesse du conteneur, déjà en échec avant. |
| `test_phase3b` (taxis) | Échec intermittent déjà connu. |
| `test_i0202` (revenu médian) | 2 échecs sur 4 avec la nouvelle version, 0 sur 4 avec l'ancienne. Le revenu avance par paliers et 49 % des ménages sont juste sous le palier (48,7 % avant, 48,9 % après, 12 villes par version) : la médiane bascule au hasard. L'ancienne version bascule aussi (1 ville sur 12). |
| `test_i0603` (démarche abandonnée) | 1 échec, puis 2 réussites sur 2 pour chaque version. Après l'abandon, le tirage du jour peut redésigner la même personne (environ 1 fois sur 22). Défaut du test, non corrigé. |
| `test_input` | A besoin d'une fenêtre. Avec fenêtre : plantage après 36 contrôles, connu depuis décembre (`propagate_notification`, signal 11), dans l'écran virtuel d'ici. |
| `test_ui`, `test_ui_rapide` | Sans écran, les captures sont impossibles. `test_ui_rapide` passe avec fenêtre. |

**Non terminé ou non lancé :** `test_i0111_fenetre` (3 contrôles réussis puis arrêt demandé ; avec fenêtre, même plantage connu), la relance de `test_input` (10 contrôles réussis puis arrêt), `controle_code.py` sur la version finale, `test_perf`, `test_v11_simulation`, `test_v11_endurance`. Le menu de tests n'a pas été essayé sous Windows.

## 7. À vérifier sur le PC

1. Première ouverture dans l'éditeur : les 42 images sont réimportées (environ une minute ici), une seule fois.
2. Aspect des façades, routes, toits et planètes.
3. Fluidité en ville, puis après un retour au menu et dans une deuxième ville.
4. Pause : le ralentissement à 30 images par seconde ne doit pas gêner ; la moindre action rend la cadence normale.
5. Fin de journée en vitesse × 8 : plus d'à-coup net.

## 8. Remarqué, non traité

- Le petit affichage de mesures (`PerfLog`) reste visible même si « Mesures à l'écran » est sur « Non ». C'était déjà le cas.
