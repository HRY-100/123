# Age Of Serenity — ce qui change par rapport à CITÉ

Age Of Serenity est la version stratégie en temps réel de CITÉ. Elle part de CITÉ (écran « Cadran », Gestion
« Cockpit ») et garde sa ville : même zonage, mêmes habitants, mêmes services. [PI] = valeur proposée, à régler.

## 1. Catégorie « Défense » (23 décembre 2026, à valider)

Demande du propriétaire : garder le zonage, ajouter une seule catégorie de bâtiments, la défense. Douzième outil du
Cadran, touche **B**. Un bâtiment militaire se pose au bord d'une route, comme un service.

| Bâtiment | Type | Terrain | Prix [PI] | Entretien par mois [PI] | Personnel sans diplôme / qualifié / très qualifié [PI] | Disponible dès [PI] |
|---|---|---|---|---|---|---|
| Tour de guet | 34 | 1 × 1 | 1 500 € | 60 € | 3 / 0 / 0 | Hameau |
| Caserne | 33 | 2 × 2 | 6 000 € | 300 € | 20 / 4 / 1 | Village |
| Terrain d'exercice | 35 | 3 × 2 | 2 500 € | 100 € | 2 / 3 / 0 | Village |
| Arsenal | 36 | 2 × 2 | 8 000 € | 250 € | 4 / 6 / 1 | Bourg |
| Fort | 37 | 3 × 3 | 20 000 € | 500 € | 16 / 4 / 1 | Bourg |
| Poste radar | 38 | 1 × 1 | 5 000 € | 200 € | 0 / 3 / 1 | Ville |
| Base aérienne | 39 | 4 × 3 | 45 000 € | 1 200 € | 8 / 12 / 5 | Grande ville |

- Chantier, tranches de paiement, entretien, fiche, démolition et sauvegarde : les règles des services, inchangées.
- Le personnel est recruté parmi les habitants. Un seul budget, « Défense », règle les sept types (Gestion › Budget).
- Recherche de Gestion : « Construire : Caserne », et ainsi de suite pour les bâtiments disponibles.
- Les noms viennent des fiches civ-1. Ces fiches ne donnent ni prix, ni durée, ni points de vie.
- Données : `bench/city_data.gd` (`SVC`, `DEFENSE`, `POSES`, `SVC_UNLOCK`, `B_DEF`), `bench/institutions.gd` (`NEED`).
  Dessin : `bench/defense.gd`. Essai : `outils/tests/test_defense.gd`.

**Pas encore là** : unités, combat, points de vie, adversaires, portée des tours. Un bâtiment militaire occupe du
terrain, coûte de l'argent et emploie des habitants ; il ne protège de rien.

## 2. Nom du projet et sauvegardes

Le projet s'appelle « Age Of Serenity » : ses parties sont dans leur propre dossier
(`%APPDATA%\Godot\app_userdata\Age Of Serenity`). Les villes de CITÉ n'y apparaissent pas et ne risquent rien : CITÉ ne
connaît pas les types 33 à 39, une ville qui en contient ne doit donc pas lui être donnée.

## 3. Zoom rapide (23 décembre 2026, à valider)

Le passage entre l'orbite et la ville charge moins longtemps : calculs sur les autres cœurs, planète et dernière ville
gardées en mémoire, préparation dès 60 km d'altitude. Même travail dans CITÉ. Mesures et règles : fin du §18 de
`CITE_SIMULATION_SOCIETALE/10_PLANETE_ZOOM_CONTINU.md`. Essais : `outils/tests/test_memoire.gd` et `test_approche.gd`.

## 4. Modèles 3D par âge (23 décembre 2026, lot d'essai, à valider)

Onze installations de l'Âge I et le même logement aux douze âges, fabriqués par `outils/blender/ages/`. Règles de
cohérence, images et reste à faire : `docs/CHARTE_VISUELLE.md`.

**Pas encore là** : ces modèles ne sont pas dans le jeu. Rien ne change à l'écran tant qu'ils ne sont pas branchés.

## 5. Passage d'un âge à l'autre (23 décembre 2026, proposition à valider)

Conditions des onze passages et rôle de l'Âge XII : `docs/PASSAGE_DES_AGES.md`. Arbre de l'Âge I fourni par le propriétaire : `docs/ARBRE_AGE_01.md`. Arbre complet des douze âges : `docs/ARBRE_DES_AGES.md` (produit par `outils/arbres/generer.py`). **Pas encore là** : rien n'est programmé.

## 6. Zonage par âge (validé par le propriétaire le 24 décembre 2026)

Les zones s'ouvrent une par une : agricole et résidentielle (Âge III), commerciale (IV), industrielle (V), bureaux (VI). Chacune a un
monument unique qui se transforme à chaque âge et donne un pouvoir au joueur. Détail : `docs/ARBRE_DES_AGES.md`, partie 4.
À partir de l'Âge VI, les civils sont autonomes et le joueur dirige six équipes, automatiques par défaut : pompiers, police, hôpital,
éboueurs, militaires, ouvriers des travaux publics.
« S'installer » : le joueur sélectionne des travailleurs, puis clic droit sur une zone ; ils y bâtissent leur maison et deviennent des
habitants autonomes. À chaque passage d'âge, la ville se transforme rue par rue en partant des monuments, et les métiers changent avec elle.
Le marché est le cœur de la ville : il nourrit les habitants, verse au joueur 10, 20 ou 30 % de ce que produisent les zones, et gagne une
fonction à chaque âge (commandes, contrats, exposition universelle…). Un contrat remplace un gisement absent de la carte.
Trois bâtiments s'ajoutent à l'Âge VI : commissariat, caserne de pompiers, décharge.
Les nombres restent à essayer. **Pas encore là** : rien n'est programmé, le zonage actuel du jeu est inchangé.

## 7. Quatre ressources, du début à la fin (validé par le propriétaire le 24 décembre 2026)

Nourriture, énergie, matériaux, argent : quatre compteurs qui changent de forme avec l'âge (bois → charbon → pétrole → électricité, par exemple).
Un âge se paie avec ce que l'âge d'avant produisait. Une évolution sautée peut toujours être rattrapée. Aucun passage ne demande d'adversaire.
Détail : `docs/ARBRE_DES_AGES.md`, parties 1 à 3. **Pas encore là** : rien n'est programmé.
