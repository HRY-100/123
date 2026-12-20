# État de continuité — Age of Serenity

À tenir à jour à chaque lot. Dernière mise à jour : 20 décembre 2026.

## Où on en est

- **Lot R0 « Fondations »** : livré sur la branche `claude/project-thread-vc7krh`, en attente de
  validation d'Antoine.
  - Projet Godot 4.7.2, autoload `Donnees`, écran d'accueil explorateur de fiches.
  - Référentiel civ-1 importé tel quel dans `donnees/civ1` (aucune fiche modifiée).
  - Tests : `test_referentiel` 10/10 OK, `test_controle` 24/24 OK (Godot 4.7.2 Linux, sans écran).
- Le dépôt était vide : aucun tag « avant-R0 » possible. Tag de repli à partir de maintenant : `R0`.

## Règles de travail

- Réponses en français.
- Créer un tag `avant-X` avant chaque intervention X.
- Lancer les tests un par un.
- Tenir ce fichier à jour.
- Raccourcis : » = étape suivante ; ○ = je valide ; ● = je valide avec tes recommandations.

## Décisions de conception

Voir `docs/VISION.md`.

## Prochain lot : R1 « Plusieurs cartes »

2 à 3 cartes voisines, zoom continu carte ↔ planète, routes entre cartes, simulation résumée
des cartes non affichées.

## Points ouverts

- Les 833 fiches sont « à valider » : coûts, statistiques et prérequis vides. Elles seront
  complétées âge par âge au fil des lots, puis validées par Antoine.
- Le catalogue civ-1 porte encore l'ancien nom de projet dans son champ `projet` ; il n'est pas
  utilisé par le jeu.
