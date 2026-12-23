# État de continuité — Age of Serenity

À tenir à jour à chaque lot. Dernière mise à jour : 23 décembre 2026.

## Où on en est

- **23 décembre 2026 : CITÉ mise à jour dans ce dépôt** (tag local de repli `avant-maj-cite`).
  - Antoine a précisé le but : prendre CITÉ pour en faire le RTS interplanétaire, pas refaire
    un jeu. Le dépôt contient désormais CITÉ telle que dans cit-s (main, a2ed919), le jeu démarre
    sur CITÉ ; cit-s reste intact.
  - Gardés en plus : référentiel civ-1 (R0) et prototype de cartes R1 (scène à part).
  - Tests passés un par un (Godot 4.7.2 Linux, sans écran) : test_referentiel 10/10,
    test_controle 24/24, test_monde 22/22, test_vue_monde 13/13 ; CITÉ : test_planete 22,
    test_fonder 27, test_villes 25, test_echanges 43, test_systeme 54, test_solaire 59,
    test_sol_reel 27, test_relief 21, test_descente 26, test_remontee 24, aucun échec.
    Séries longues de CITÉ (lot 5+, performances) non relancées.
  - La fusion du 20 décembre (ancienne CITÉ bdb32d2 + vue R1) est abandonnée : la planète de
    CITÉ fait mieux.

- **Lot R1 « Plusieurs cartes »** : livré sur la branche `claude/project-thread-vc7krh`
  (tag local `R1`, repli `avant-R1`), en attente de validation d'Antoine.
  - Planète de 32 cartes (8 × 4, cartes de 128 × 128 cellules de 10 m), relief par bruit 3D sur
    la sphère : bords raccordés exactement, tour complet en longitude. Projection
    longitude/latitude simple ; cube-sphère prévu au lot R6.
  - Trois villes sur trois cartes voisines, routes A* entre cartes avec points de passage.
  - Simulation à deux vitesses : carte affichée en détail chaque mois, autres en résumé
    (rattrapage tous les 12 mois ou à l'affichage). Transport de nourriture par les routes.
  - Vue 3D : carte visée + 8 voisines, vue planète par fondu, clic pour redescendre.
  - Tests : `test_monde` 22/22 OK, `test_vue_monde` 13/13 OK (Godot 4.7.2 Linux, sans écran).
  - À vérifier sur le PC d'Antoine : fluidité de la vue de près, aspect des couleurs.
- **Lot R0 « Fondations »** : validé par Antoine le 20 décembre 2026.
  - Projet Godot 4.7.2, autoload `Donnees`, écran d'accueil explorateur de fiches.
  - Référentiel civ-1 importé tel quel dans `donnees/civ1` (aucune fiche modifiée).
  - Tests : `test_referentiel` 10/10 OK, `test_controle` 24/24 OK (Godot 4.7.2 Linux, sans écran).
- Le dépôt était vide : aucun tag « avant-R0 » possible. Les tags (`R0`, `avant-R1`, `R1`) sont locaux : leur envoi échoue (même blocage que pour CITÉ).

## Règles de travail

- Réponses en français.
- Créer un tag `avant-X` avant chaque intervention X.
- Lancer les tests un par un.
- Tenir ce fichier à jour.
- Raccourcis : » = étape suivante ; ○ = je valide ; ● = je valide avec tes recommandations.

## Décisions de conception

Voir `docs/VISION.md`.

## Prochain lot : R2 « Âges I et II jouables »

Zones adaptées (le terrain dit la ressource), stocks par ville, troc, premières chaînes de
production, fiches des âges I et II complétées.

## Points ouverts

- Les 833 fiches sont « à valider » : coûts, statistiques et prérequis vides. Elles seront
  complétées âge par âge au fil des lots, puis validées par Antoine.
- Le catalogue civ-1 porte encore l'ancien nom de projet dans son champ `projet` ; il n'est pas
  utilisé par le jeu.
