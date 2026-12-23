# Analyse des CSV de la série 1 (10 déc. 2026, 22 h 08 à 22 h 26) et de resume.txt

Moyennes par tranches de 10 s (GPU, en ms par image) :
- Profil 1 000 : 70 à 72,5 sur toute la durée, sans variation.
- Profil 25 000 : 71 à 74 sur toute la durée, sans variation.
- Profil 10 000 : 24 à 48 pendant les 90 premières secondes, puis **saut brutal à 95–98** jusqu'à la fin. Ce n'est pas le cycle jour / nuit (un jour dure 15 s à × 8, aucune oscillation de cette période).

`resume.txt` contient aussi des essais antérieurs : à 20 h 51, même profil 1 000, même fenêtre, **GPU 15,9 ms (47 img/s)**, contre 71 ms à 22 h 08.

Cause trouvée dans le code (CONSTATÉ) : la « qualité automatique » du jeu (`diagnostics.gd:208`, activée par défaut, option `qualite_auto`) change le niveau de qualité 0 à 6 toutes les 4 s selon la vitesse moyenne des images. `mesure_pc.gd` ne la coupait pas : les essais n'ont donc pas été faits avec les mêmes réglages graphiques, et le niveau réel n'était pas enregistré. Les écarts entre 15,9 et 98 ms ne sont pas interprétables tant que ce point n'est pas corrigé. Une baisse de fréquence de la carte en chauffe (portable) reste possible et n'est pas vérifiée.

Correction de l'outil : qualité automatique coupée, niveau fixé par `--qualite` (0 par défaut), niveau écrit dans chaque ligne du CSV et dans le résumé. Suivi de la carte par `nvidia-smi` en parallèle (température, fréquence, raisons de bridage).

Conclusion maintenue : la carte graphique limite (GPU 48 à 72 ms contre 2 à 4 ms de rendu côté processeur dans tous les essais de la série). Les valeurs chiffrées de la série 1 ne servent pas de référence.

## Série 2, profil 25 000 en qualité 0 (10 déc., 23 h 20) — non retenue

Résumé : « qualité 0→6 », 16,7 img/s, GPU 57,3 ms. Le propriétaire a changé un réglage dans le jeu pendant l'essai. Tout changement de réglage relit les options du joueur, dont « Qualité automatique : Oui », ce qui la rallume malgré l'outil. Réglages du jeu différents des essais précédents (anticrénelage non, limite 30 img/s, fenêtre 1836 × 1080). À refaire avec « Qualité automatique : Non » dans les paramètres du jeu et sans rien toucher pendant la série.
