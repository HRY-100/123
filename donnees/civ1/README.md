# CIV-1 FR — Référentiel des 12 âges

Cette archive regroupe les éléments de conception déjà produits pour les douze âges de la progression civilisationnelle.

## Structure

Chaque dossier `Age-N_Sys-Sol` contient un `README.md` consacré à l'âge correspondant.

## Chronologie

1. **Âge I — Préhistoire : chasseurs-cueilleurs** — Paléolithique ; chronologie variable selon les régions.
2. **Âge II — Néolithique et premières civilisations** — Période indicative : environ 10 000 à 3 000 avant notre ère, avec de fortes différences régionales.
3. **Âge III — Antiquité** — Des premières civilisations étatiques de l'Antiquité jusqu'à l'Antiquité tardive ; dates variables selon les régions.
4. **Âge IV — Moyen Âge** — Du haut Moyen Âge à la fin du Moyen Âge ; dates et évolutions variables selon les régions.
5. **Âge V — Renaissance** — Période de conception indicative : 1450–1750.
6. **Âge VI — Révolution industrielle** — 1750–1914 ; les deux guerres mondiales et les chars/avions de combat opérationnels appartiennent à l'Âge VII.
7. **Âge VII — Ère moderne et mécanisation** — Cadre indicatif : 1914–1945/1950. La borne finale doit être fixée dans l'équilibrage général.
8. **Âge VIII — Ère atomique** — 1945–1991.
9. **Âge IX — Ère numérique et autonome** — 1991–2026, avec ouverture vers les technologies émergentes de la fin des années 2020.
10. **Âge X — Ère d'exploitation spatiale** — Futur proche à intermédiaire ; technologies plausibles et spéculatives à distinguer.
11. **Âge XI — Ère de colonisation planétaire** — Futur spéculatif ; colonisation durable de plusieurs mondes du système solaire.
12. **Âge XII — Ère interstellaire** — Futur spéculatif ; distinguer les extrapolations scientifiques des technologies fictives.

## Convention de lecture

- Les dates sont indicatives et peuvent varier selon les régions.
- Les exemples d'équipements ou d'infrastructures ne signifient pas qu'ils étaient disponibles partout ni pendant toute la période.
- Les systèmes Godot listés sont des propositions d'architecture, pas des systèmes déjà intégrés.
- Les coûts, durées, statistiques, conditions précises de déblocage et équilibrages ne sont pas fixés dans cette compilation.
- Pour les âges X à XII, les technologies plausibles, spéculatives et fictives doivent rester explicitement distinguées.

## Éléments à compléter lors de la consolidation

- Référentiel d'identifiants stables pour chaque bâtiment, unité, technologie et ressource.
- Conditions exactes de déblocage et dépendances entre âges.
- Disponibilité régionale et variantes culturelles.
- Coûts, temps de construction, entretien, effectifs et statistiques de gameplay.
- Arbres technologiques et règles de transition entre les âges.
- Validation historique et technique des éléments encore génériques.

## Structure standard de chaque âge

Chaque dossier `Age-N_Sys-Sol` conserve son `README.md` général et contient désormais les dix sous-dossiers suivants :

- `Batiments/` — Bâtiments, constructions et bâtiments fonctionnels.
- `Unites/` — Unités civiles, militaires, spécialisées et personnel.
- `Technologies/` — Technologies, découvertes, savoir-faire et améliorations.
- `Ressources/` — Ressources naturelles, matières premières et produits transformés.
- `Infrastructures/` — Réseaux, voies de transport, installations territoriales et équipements collectifs.
- `Gouvernance/` — Organisation politique, institutions, administration et société.
- `Economie/` — Production, échanges, activités économiques et logistique civile.
- `Militaire/` — Organisation militaire, doctrines, armements, défense et opérations.
- `Systemes/` — Systèmes de simulation proposés pour l'implémentation dans Godot.
- `Progression/` — Périodes, phases historiques, conditions de transition et limites chronologiques.

Les rubriques sans contenu détaillé validé sont présentes avec un fichier `README.md` de préparation. Aucun contenu historique ou gameplay manquant n'a été inventé pour les remplir.
