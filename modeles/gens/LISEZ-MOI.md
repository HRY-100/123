# Mouvements des personnes

`gestes.res` contient douze mouvements de la **Universal Animation Library** de Quaternius (version libre « Standard »),
transposés sur le squelette des personnes du jeu (`bench/ages/corps.gd`) : attente, marche, course, conversation, travail
à genoux, poussée, coup d'épée, visée, tir, rechargement, position assise, mort.

- Auteur : Quaternius, https://quaternius.com
- Licence : CC0 1.0 (texte dans `LICENCE_CC0.txt`) : usage, modification et diffusion libres, sans obligation de crédit.
  Le jeu le cite quand même dans ses Crédits.
- Origine : https://github.com/J-Ponzo/gltf-universal-animation-library, copie du 10 juin 2025 de
  https://quaternius.itch.io/universal-animation-library.
- La course du jeu est à mi-chemin de leur marche et de leur course : la leur va à 5 m/s, nos gens à 3.
- Le fichier d'origine (4 Mo) n'est pas dans le dépôt. Pour refaire `gestes.res` ou y ajouter un mouvement :

      SOURCE=…/AnimationLibrary_Godot_Standard.gltf godot --headless --path . --script res://outils/animations/transposer.gd

Couper à la hache, piocher, lancer, tirer à l'arc, pêcher et manier la fronde ou la pique ne sont pas dans cette
bibliothèque : ces gestes restent calculés dans `corps.gd`.
