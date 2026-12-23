# Essai 2 — profil 1 000, PC du propriétaire, 10 déc. 2026 à 22 h 08 (reçu par message, chemin utilisateur masqué)

Statut : **valable**. Météo fixée (clair), aucune intervention pendant l'essai, réglages NVIDIA « performances maximales » pour Godot. Pilote NVIDIA toujours celui de novembre 2021 (Vulkan 1.2.186).

- Carte : NVIDIA GeForce GTX 1050 Ti, Forward+. Fenêtre 1920 × 1080, résolution 3D 100 %, anticrénelage 4×. Synchronisation verticale et limite d'images coupées par l'outil.
- Démarrage complet en 8,8 s.
- Ville : 1 392 bâtiments ; population de départ 1 000, **4 549 habitants à la fin** (la ville grandit seule pendant l'essai : 12 jours simulés à × 8). Le profil « 1 000 » correspond donc à une petite ville de 1 000 à 4 500 habitants.
- 2 336 images en 180 s : **13,0 images/s** ; image moyenne 77,1 ms, 99e centile 116,5 ms, max 166,7 ms ; toutes les images au-dessus de 50 ms.
- Rendu côté processeur : moyenne 2,0 ms (99e centile 4,5). **Rendu GPU : moyenne 71,3 ms (99e centile 75,1).**
- Mémoire statique 192 Mo.

Comparaison avec l'essai 1 (faussé) : GPU 88,6 → 71,3 ms en moyenne, 99e centile 199 → 75 ms (beaucoup plus régulier sans pluie ni mesure intégrée).

Conclusion : la carte graphique limite seule (71 ms GPU contre 2 ms processeur). Le budget de 16,7 ms par image est dépassé d'un facteur 4 environ avec les réglages graphiques actuels. Risque R4 confirmé.
