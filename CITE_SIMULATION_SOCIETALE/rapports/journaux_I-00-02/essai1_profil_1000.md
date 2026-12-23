# Essai 1 — profil 1 000, PC du propriétaire, 10 déc. 2026 (reçu par message, chemin utilisateur masqué)

Statut : **à refaire**. La mesure intégrée du jeu (« Mesurer les performances », menu pause) a tourné pendant l'enregistrement : elle coupe et rallume les effets un par un, ce qui fausse une partie des images. Météo non fixée (la pluie coûte environ 36 ms au GPU).

Valeurs reçues (indicatives seulement) :
- Carte : NVIDIA GeForce GTX 1050 Ti, Vulkan 1.2.186, Forward+. Fenêtre 1836 × 1080, résolution 3D 100 %, anticrénelage 4×.
- Démarrage complet en 8,4 s.
- Ville : 1 392 bâtiments, 2 241 habitants, 5 jours simulés en 180 s à × 8.
- 2 088 images, 11,6 images/s ; image moyenne 93,8 ms, 99e centile 203 ms, max 377 ms ; 1 947 images de plus de 50 ms.
- Rendu côté processeur : moyenne 2,3 ms (99e centile 8,7). Rendu GPU : moyenne 88,6 ms (99e centile 199).
- Mémoire statique 213 Mo.

Mesure intégrée du jeu (référence 151,1 ms par image à × 1, dont GPU 148,7 ms). Gains annoncés si on coupe :
résolution 3D à 80 % +42,6 ms ; horizon lointain +41,9 ; anticrénelage +40,5 ; pluie +35,8 ; halo lumineux +21,5 ; sonde de reflets +3,8 ; habitants (calcul) +1,2 ; ombres du soleil +0,8 ; ombres douces 0 ; forêts et rochers 0 ; brouillard −0,8 ; bus et camions −7,8 ; voitures −11,0 ; herbe 3D −12,0 ; piétons −17,3 (les valeurs négatives sont du bruit de mesure).

Messages « leaked at exit » et « NativeCommandError » en fin de journal : sans conséquence (fermeture d'un script de test, et PowerShell qui affiche en rouge les messages d'erreur standard).

Conclusion provisoire : la carte graphique limite tout (88,6 ms GPU contre 2,3 ms processeur). Risque R4 confirmé.
