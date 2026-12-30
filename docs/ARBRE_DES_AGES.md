# Age Of Serenity : l'arbre des douze âges

**Statut : concept. Programmés : l'Âge I (le camp, ses 19 évolutions et ses 12 bâtiments) ; l'Âge II (le passage, ses 14 évolutions, ses 12 bâtiments, ses raids ; le défenseur, le frondeur et l'archer s'y forment) ; l'Âge III (le passage, ses 16 évolutions, ses 10 bâtiments, son armée, ses zones agricole et résidentielle) ; l'Âge IV (le passage, la ville refaite rue par rue, ses 12 évolutions, ses bâtiments, son armée, sa zone commerciale) ; l'Âge V (le passage, ses 15 évolutions, ses bâtiments, son armée, sa zone industrielle, les contrats de la Bourse, les paysans en trop qui changent de zone, le marché qui achète à la réserve) ; l'Âge VI (le passage, la ville refaite rue par rue, ses 14 évolutions, sa mine, ses usines, sa gare, ses trains et ses camions, son armée et sa réserve, sa zone de bureaux, les rayons du Grand magasin, ses équipes et ce qui arrive en ville) ; l'entrée dans l'Âge VII (le passage, les trois monuments, la ville refaite rue par rue) ; `docs/AGE_OF_SERENITY.md`, parties 8, 9 et 14 à 43.** 171 évolutions, 133 bâtiments, dont 49 sont la nouvelle forme d'un bâtiment plus ancien.
Fichier produit par `outils/arbres/generer.py` : corriger `outils/arbres/donnees.py`, pas ce document.

- L'Âge I suit le document du propriétaire du 23 décembre 2026. Les autres âges suivent les fiches civ-1.
- ★ = ajout proposé, absent du document (Âge I) ou des fiches (Âges II à XII).
- ◆ = demande d'autres civilisations. Jamais obligatoire : on peut passer tous les âges sans adversaire.
- Tous les nombres sont des propositions, jamais essayées en partie.
- Corrigé le 24 décembre 2026 : blocages, incohérences et doublons (liste en partie 6).

## 1. Les règles

1. **Chaque évolution se sent.** Un gain visible d'au moins 25 %, ou une nouvelle possibilité. Jamais seulement « moins de pertes ».
2. **Chaque évolution se complète avec une autre.** Exemple de l'Âge I, ce qu'une personne rapporte par minute. En viande : 20 sans recherche, 30 avec A2, 36 avec A1 et A2. En bois : 20, puis 30 avec A1, 45 avec A1 et A4.
3. **On recherche dans un bâtiment, contre des ressources et du temps.** Le bâtiment est occupé pendant ce temps, comme dans Age of Empires.
4. **Certains bâtiments en demandent un autre**, ou demandent une évolution, parfois d'un âge passé.
5. **Un âge se paie avec ce que l'âge d'avant produisait.** On n'attend jamais une ressource qu'on ne sait pas encore produire.
6. **On peut toujours rattraper.** Une évolution sautée reste à rechercher plus tard, au prix de son âge.
7. **Le passage d'âge se recherche au bâtiment principal**, quand les conditions sont remplies. Si une condition tombe, la recherche attend, puis reprend.
8. **Rien ne disparaît.** Les bâtiments restent et se transforment sur place (partie 5). La nouvelle forme garde tout ce que l'ancienne savait faire. On ne revient pas à l'âge précédent.
9. **Une zone à la fois.** Elle s'ouvre quand faire la même chose à la main devient lassant (partie 4).
10. **Pas de route, pas de service.** Dès l'Âge I et à tous les âges, un bâtiment qu'aucune route ne relie au bâtiment principal est inactif : il ne loge, ne reçoit, ne cherche et ne produit rien, et ne compte pas pour passer à l'âge suivant. À l'Âge I, les routes sont gratuites ; à l'Âge II, elles coûtent 1 pierre tous les 2 m, et 2 pierres à l'Âge III, une fois pavées. Décidé par le propriétaire les 24 et 26 décembre 2026.
11. **Aucun objectif de population.** Le nombre d'habitants n'ouvre ni un âge, ni une zone, ni une évolution, ni un bâtiment, et ne fait pas gagner la partie (demande du propriétaire, 27 décembre 2026).

**Coûts.** Chaque âge a une unité de coût.

| Recherche | Coût | Durée |
|---|---|---|
| Petite | 1 unité | ½ jour (1 minute) |
| Moyenne | 2 unités | 1 jour (2 minutes) |
| Grande | 4 unités | 2 jours (4 minutes) |
| Passage d'âge | 8 unités | selon l'âge |

**Branches.** A : tronc commun. B et C : les voies vers l'âge suivant. D : spécialisations. E (F à l'Âge I) : combat. À l'Âge I, les branches D et E sont celles du document : élevage et agriculture. À l'Âge XII, F est la recherche extrême.

## 2. Vue d'ensemble

| Âge | Date d'entrée ★ | Unité de coût | Évolutions | Minimum pour passer | Passage |
|---|---|---|---|---|---|
| I Préhistoire | 12 000 av. J.-C. | 50 nourriture + 50 bois | 19 | de 6 à 9 | 3 jours |
| II Néolithique | 8 000 av. J.-C. | 100 nourriture + 75 bois | 14 | de 5 à 7 | 3 jours |
| III Antiquité | 800 av. J.-C. | 150 nourriture + 100 pierre | 16 | de 5 à 7 | 5 jours |
| IV Moyen Âge | 500 | 150 bois + 100 pièces | 12 | de 5 à 6 | 4 jours |
| V Renaissance | 1450 | 300 pièces + 150 fer | 15 | de 4 à 7 | 4 jours |
| VI Révolution industrielle | 1800 | 500 pièces + 250 fer | 14 | 7 | 5 jours |
| VII Ère moderne | 1914 | 800 billets + 400 acier | 13 | 7 | 5 jours |
| VIII Ère atomique | 1945 | 1 200 billets + 500 acier | 15 | de 5 à 6 | 5 jours |
| IX Ère numérique | 2000 | 2 000 billets + 800 silicium | 15 | 5 | 6 jours |
| X Exploitation spatiale | 2040 | 3 000 crédits + 1 000 silicium | 13 | de 6 à 7 | 6 jours |
| XI Colonisation planétaire | 2100 | 5 000 crédits + 2 000 alliages | 13 | 7 | 8 jours |
| XII Ère interstellaire | 2300 | 8 000 crédits + 4 000 composants | 12 | dernier âge | sans objet |

Les onze recherches de passage durent 54 jours, soit 1 h 48 à vitesse normale.

**Entre deux âges, des générations passent.** Validé par le propriétaire le 24 décembre 2026. Une année de vie dure 3 jours de jeu : sans ce bond, les 8 premières personnes pourraient voir l'ère interstellaire. À chaque passage, la date saute et chaque habitant est remplacé par un descendant : même famille, même maison, même métier.

## 3. Quatre ressources, du début à la fin

Validé par le propriétaire le 24 décembre 2026. Le joueur voit toujours quatre compteurs. Leur forme change avec l'âge, leur place non.

| Âge | Nourriture | Énergie | Matériaux | Argent |
|---|---|---|---|---|
| I | Viande, poisson, baies | Bois | Pierre | Aucun : on échange |
| II | Blé, viande, lait | Bois | Pierre, cuivre | Or |
| III | Pain, huile | Bois | Pierre, fer | Pièces |
| IV | Farine, poisson | Bois | Pierre, fer | Pièces |
| V | Produits des marchés | Bois | Fer | Pièces |
| VI | Conserves | Charbon | Acier | Billets |
| VII | Lait et viande d'usine | Pétrole | Acier | Billets |
| VIII | Produits surgelés | Électricité | Silicium | Billets |
| IX | Produits des fermes connectées | Électricité, soleil | Silicium | Crédits |
| X | Produits des serres | Réacteur | Alliages | Crédits |
| XI | Produits des fermes verticales | Réacteur | Composants | Crédits |
| XII | Écosystèmes fermés | Fusion | Composants | Crédits |

**D'où viennent l'énergie et les matériaux**

| Âge | Énergie | Matériaux |
|---|---|---|
| I | ramassé à la main | ramassé à la main |
| II | ramassé à la main | ramassé à la main |
| III | ramassé à la main | Forge |
| IV | ramassé à la main | Forge |
| V | ramassé à la main | Fonderie royale |
| VI | Mine de charbon | Usine sidérurgique |
| VII | Puits de pétrole | Usine sidérurgique |
| VIII | Centrale électrique | Usine de semi-conducteurs |
| IX | Centrale électrique | Usine de semi-conducteurs |
| X | Réacteur nucléaire spatial | Usine de composants |
| XI | Réacteur nucléaire spatial | Complexe industriel |
| XII | Commandement de système | Usine de structures |

- **L'ancien stock n'est pas perdu.** Le compteur garde ce qu'il contient, et l'ancienne forme sert encore à construire. Un coût de 500 acier se paie donc avec le compteur Matériaux.
- **Le reste, ce sont des gisements** (terres rares, uranium, lithium, cobalt et nickel) : on les a ou on ne les a pas. Ils ne sont pas comptés. Ce qui manque s'achète par contrat à partir de l'Âge V (partie 4).
- **Travailleurs aux champs.** À chaque âge, il faut moins de monde pour nourrir la ville. Les bras libérés remplissent la zone suivante.

| Âge | Aux champs ★ | Un paysan doit produire | Avec toutes les évolutions |
|---|---|---|---|
| III | 8 sur 10 | × 1 | × 1,25 |
| IV | 6 sur 10 | × 1,33 | × 1,95 |
| V | 5 sur 10 | × 1,6 | × 2,44 |
| VI | 3 sur 10 | × 2,67 | × 3,05 |
| VII | 1 sur 10 | × 8 | × 9,16 |
| VIII | 1 sur 20 | × 16 | × 18,3 |
| IX | 1 sur 40 | × 32 | × 36,6 |

Les recherches ne deviennent jamais plus de 3,54 fois plus rapides, toutes évolutions réunies.

## Âge I : Préhistoire

8 personnes, 4 hommes et 4 femmes. L'une tire une charrette qui porte de quoi bâtir la grande tente communautaire. Le joueur choisit l'endroit, elles la bâtissent, puis chassent, cueillent, ramassent du bois et de la pierre.

**Bâtiment principal :** Grande tente communautaire. **Unité de coût :** 50 nourriture + 50 bois.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Outils rudimentaires | Grande tente communautaire | rien | petite | Récolte + 50 % ; bois et pierre portés + 50 % | A2, A4 |
| A2 | Conservation alimentaire | Grande tente communautaire | rien | petite | Viande, poisson et fruits portés × 2 | A1 |
| A3 | Outils de construction | Grande tente communautaire | A1 | moyenne | Bâtiments 25 % moins chers ; ouvre les constructions permanentes | A1 |
| A4 | Contenants | Grande tente communautaire | rien | petite | Graines, bois et pierre portés × 2 | A1, A2 |
| A5 | Transmission des savoirs ★ | Grande tente communautaire | A4 | moyenne | Recherches 25 % plus rapides | A1 |
| B1 | Observation animale | Grande tente communautaire | A3 | petite | Animaux capturables marqués sur la carte, chances de capture + 50 % | B2 |
| B2 | Techniques de capture | Grande tente communautaire | B1 | moyenne | Ouvre les pièges, la capture vivante et l'enclos | B1 |
| B3 | Apprivoisement | Enclos rudimentaire | rien | moyenne | Domestication 2 fois plus rapide ; ouvre la ferme d'élevage | B2 |
| C1 | Observation végétale | Grande tente communautaire | A3 | petite | Zones fertiles visibles sur la carte, cueillette + 25 % | A2 |
| C2 | Sélection des semences | Grande tente communautaire | C1 | moyenne | Récolte des parcelles + 25 % ; ouvre les parcelles et le grenier | A4 |
| C3 | Outils agricoles primitifs | Parcelles agricoles primitives | rien | petite | Champs préparés 2 fois plus vite | C2 |
| D1 | Organisation des troupeaux | Ferme d'élevage primitive | rien | moyenne | 10 animaux par éleveur au lieu de 5 | D3 |
| D2 | Installations et prairies | Ferme d'élevage primitive | rien | moyenne | Moitié moins de nourriture à apporter aux animaux ; ouvre la prairie | D1 |
| D3 | Gestion de la reproduction | Ferme d'élevage primitive | rien | moyenne | Naissances du troupeau 2 fois plus fréquentes | D1 |
| E1 | Entretien des cultures | Parcelles agricoles primitives | C3 | moyenne | Récolte des parcelles + 25 % de plus | C2 |
| E2 | Cycles agricoles | Parcelles agricoles primitives | E1 | moyenne | Attente entre deux récoltes divisée par 2 | E1 |
| E3 | Outils agricoles perfectionnés | Atelier de fabrication | E2 | grande | 1 personne par parcelle au lieu de 2 | E2 |
| F1 | Armes de jet ★ | Atelier de fabrication | rien | petite | Portée de chasse et de combat × 2 | B1 |
| F2 | Arc ★ | Atelier de fabrication | F1 | moyenne | Ouvre l'archer ; chasse + 50 % | A2 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Grande tente communautaire | neuf | rien | Loge 8 personnes, reçoit les récoltes |
| Garde-manger communautaire | neuf | A2 + A3 | Point de dépôt de nourriture à placer près des proies et des buissons |
| Réserve de matériaux | neuf | A3 + A4 | Point de dépôt de bois et de pierre |
| Atelier de fabrication | neuf | A1 + A3 | Recherches d'outils et d'armes |
| Abri familial rudimentaire | neuf | A3 | Loge 4 personnes |
| Hutte en bois et végétaux | neuf | A3 + A4 | Loge 8 personnes |
| Enclos rudimentaire | neuf | A3 + B1 + B2 | Garde les animaux capturés vivants |
| Parcelles agricoles primitives | neuf | A3 + C1 + C2 | Première nourriture cultivée |
| Ferme d'élevage primitive | neuf | A3 + B3 + Enclos rudimentaire | Nourriture régulière sans chasse |
| Prairie d'élevage | neuf | Ferme d'élevage primitive + D2 | Les animaux s'y nourrissent seuls |
| Grenier communautaire | neuf | A3 + C2 | Point de dépôt des récoltes, double la réserve de grain |
| Camp de pêche ★ | neuf | rien | Nourriture au bord de l'eau |

### Passage à l'Âge II

**Obligatoire**
- Un garde-manger en service.
- Une habitation en service, abri ou hutte.
- Assez de logements pour toute la population.

**Au choix, 1 sur 3**
- Agricole : parcelles en service et C3.
- Pastorale : ferme d'élevage en service.
- Mixte : les deux. L'agriculture et l'élevage de l'Âge II sont alors déjà acquis.

**Recherche de passage :** 8 unités, 3 jours, à : Grande tente communautaire.

## Âge II : Néolithique

Le camp est devenu un village. La voie choisie à l'Âge I donne déjà A1 (agricole), A2 (pastorale) ou les deux (mixte).

**Bâtiment principal :** Maison communautaire. **Unité de coût :** 100 nourriture + 75 bois.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Agriculture | Maison communautaire | rien | moyenne | Ouvre le champ : 2 fois la récolte d'une parcelle | A3 |
| A2 | Domestication animale | Maison communautaire | rien | moyenne | Ouvre l'enclos et le tissage : viande et laine sans chasser | D3 |
| A3 | Techniques de stockage | Maison communautaire | rien | petite | Réserve de nourriture × 3 ; ouvre le grenier si le village n'en a pas | A1 |
| A4 | Brique crue | Maison communautaire | rien | moyenne | 15 habitants par maison au lieu de 10 ; ouvre la poterie | A3 |
| B1 | Irrigation | Champ | rien | moyenne | Ouvre le point d'eau : récolte + 50 % pour les champs autour | A1 |
| B2 | Marques administratives | Maison communautaire | A3 | moyenne | Ouvre le stockage protégé : on dépose tout au même endroit, près du travail | C1 |
| C1 | Poterie | Atelier de poterie | rien | petite | Grain et eau portés × 2 | A1, B2 |
| C2 | Tissage | Atelier de tissage | rien | petite | Habitants + 40 % de points de vie ; ouvre l'échange de tissus | C1 |
| C3 | Cuivre | Atelier de métallurgie primitive | rien | grande | Bois et pierre récoltés + 50 % | C1, D3 |
| D1 | Comptabilité | Espace de stockage protégé | rien | grande | 2 recherches en même temps au bâtiment principal, et dans toutes ses formes suivantes | B2 |
| D2 | Menuiserie | Atelier de menuiserie | rien | moyenne | Ouvre le bateau de pêche : 3 fois la pêche à pied | C1 |
| D3 | Animaux de trait ★ | Enclos d'élevage | rien | moyenne | Ouvre le chariot : 1 personne transporte pour 5 | C3 |
| E1 | Défense villageoise ★ | Maison communautaire | rien | petite | Ouvre le défenseur, le frondeur et la palissade | C2 |
| E2 | Pointes de cuivre ★ | Atelier de métallurgie primitive | C3 | moyenne | Dégâts des combattants + 50 % | E1 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Maison communautaire | Grande tente communautaire (I) | rien | Bâtiment principal : le village se dirige d'ici |
| Maison en matériaux locaux | neuf | rien | Loge 10 personnes |
| Champ | Parcelles agricoles primitives (I) | A1 | Produit 2 fois plus qu'une parcelle primitive |
| Enclos d'élevage | Ferme d'élevage primitive (I) | A2 | Viande, lait et laine |
| Grenier communautaire | Âge I | A3 | 30 jours de nourriture en réserve |
| Point d'eau aménagé | neuf | B1 | Arrose les champs proches |
| Espace de stockage protégé | neuf | B2 | Point de dépôt pour toutes les ressources |
| Atelier de poterie | neuf | A4 | Poteries et recherches |
| Atelier de tissage | neuf | A2 | Tissus et recherches |
| Atelier de métallurgie primitive | neuf | C1 | Le four de potier devient four à cuivre |
| Atelier de menuiserie | neuf | rien | Bateaux, chariots, charpentes |
| Palissade | neuf | E1 | Ferme le village aux raids |

### Passage à l'Âge III

**Obligatoire**
- Agriculture, domestication et stockage connus.
- Maison communautaire, grenier et trois champs.
- 30 jours de nourriture, sans famine.

**Au choix, 2 sur 4**
- Irrigation et point d'eau.
- Cuivre.
- Marques administratives et stockage protégé.
- Poterie et tissage, échangés avec un autre village ou des nomades de passage ★.

**Recherche de passage :** 8 unités, 3 jours, à : Maison communautaire.

## Âge III : Antiquité

Le village est devenu une cité. Elle a des métiers, des chefs et des voisins.

**Bâtiment principal :** Centre administratif. **Unité de coût :** 150 nourriture + 100 pierre.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Administration territoriale | Centre administratif | rien | moyenne | Territoire où bâtir × 2 | C1 |
| A2 | Architecture en pierre | Centre administratif | rien | moyenne | Bâtiments × 2 en points de vie ; ouvre le rempart, le temple et la zone résidentielle | D2 |
| A3 | Travail du fer ★ | Forge | rien | moyenne | Bois, pierre et métaux récoltés + 50 % | D4 |
| A4 | Monnaie | Centre administratif | rien | petite | Ouvre le marché : toute ressource peut s'acheter ou se vendre | B2, B3 |
| B1 | Écriture | Centre administratif | rien | moyenne | Ouvre le bâtiment civique ; recherches 25 % plus rapides | B2 |
| B2 | Lois et fiscalité | Bâtiment civique | A4 | moyenne | Ouvre l'impôt : 1 pièce par habitant et par jour, sans travailleur | A4 |
| B3 | Routes commerciales | Marché | rien | moyenne | Ouvre la caravane : plus la cité visitée est loin, plus elle rapporte | D1 |
| C1 | Réseaux de production | Centre administratif | A1 | moyenne | Ouvre le village : trajets 2 fois plus courts pour les champs et les forêts éloignés | A1, C2 |
| C2 | Domaines autonomes ★ | Village | rien | moyenne | Chaque village nourrit seul 100 habitants | C1 |
| C3 | Cultes communs ★ | Temple | rien | moyenne | Production + 25 % autour du temple | A2 |
| D1 | Ingénierie civile | Centre administratif | A2 | moyenne | Pave les routes et ouvre les ponts : déplacements + 50 % sur la route | B3 |
| D2 | Conduites d'eau ★ | Centre administratif | A2 | grande | Ouvre l'aqueduc : habitants par logement + 50 % | A2 |
| D3 | Diplomatie ◆ | Bâtiment civique | rien | moyenne | Ouvre l'alliance : un voisin envoie des renforts et commerce sans taxe | B3 |
| D4 | Araire ★ | Forge | A3, Animaux de trait (Âge II) | moyenne | Le bœuf tire l'outil : 4 paysans font le travail de 5 | A3 |
| E1 | Infanterie organisée ★ | Camp militaire | rien | moyenne | Ouvre l'infanterie légère, l'infanterie lourde et les formations | A3 |
| E2 | Machines de siège | Camp militaire | E1 | grande | Ouvre la machine de siège : 5 fois plus de dégâts aux murs | E1 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Centre administratif | Maison communautaire (II) | rien | Bâtiment principal |
| Grenier | Grenier communautaire (II) | rien | Le grenier communautaire, agrandi |
| Forge | Atelier de métallurgie primitive (II) | rien | Fait le fer, les outils et les armes |
| Rempart | Palissade (II) | A2 | Mur de pierre autour de la cité |
| Marché | neuf | A4 | Nourrit la ville, verse la part du joueur, achète et vend |
| Bâtiment civique | neuf | B1 | Lois, impôts, diplomatie |
| Village | neuf | C1 | Centre d'une zone agricole éloignée : dépôt et réserves |
| Temple | neuf | A2 | Rassemble la population |
| Aqueduc | neuf | D2 | Amène l'eau de loin |
| Camp militaire | neuf | rien | Forme les soldats |

### Zones et monuments

- **Agricole :** Grenier. **Cette zone s'ouvre ici.** Demande : Grenier.
- **Résidentielle :** Centre administratif. **Cette zone s'ouvre ici.** Demande : Centre administratif + A2.

### Passage à l'Âge IV

**Obligatoire**
- Administration territoriale, architecture en pierre et monnaie connues.
- Forge, grenier, rempart et marché.
- Une crise ★ (mauvaise récolte, commerce coupé ou pillards) traversée sans perdre le centre administratif. Elle commence quand le joueur lance la recherche de passage : il choisit donc son moment.

**Au choix, 2 sur 4**
- Trois villages qui se nourrissent seuls.
- Lois et fiscalité.
- Un temple et des cultes communs.
- Une caravane qui circule pendant la crise.

**Recherche de passage :** 8 unités, 5 jours, à : Centre administratif.

## Âge IV : Moyen Âge

Les grandes routes de l'Antiquité sont coupées. Les villes font revivre le commerce avec leurs halles et leurs foires.

**Bâtiment principal :** Bâtiment administratif. **Unité de coût :** 150 bois + 100 pièces.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Artisanat urbain | Bâtiment administratif | rien | moyenne | Ouvre l'atelier : une ressource transformée se vend 3 fois plus cher | A2 |
| A2 | Réseaux marchands | Marché | rien | moyenne | Ouvre la Grande Halle et la zone commerciale ; profit de chaque vente + 50 % | A1 |
| A3 | Métallurgie | Forge | rien | moyenne | Fer produit + 50 % ; ouvre l'arsenal | E2 |
| A4 | Techniques de construction | Bâtiment administratif | rien | moyenne | Maisons à étages : 2 fois plus d'habitants sur la même place | B1 |
| B1 | Charrue lourde | Domaine seigneurial | rien | moyenne | Ouvre les terres lourdes, jusque-là incultes : récolte + 25 % | B2, D1 |
| B2 | Moulins | Domaine seigneurial | rien | moyenne | Ouvre le moulin : moudre ne prend plus de bras, 4 paysans nourrissent autant que 5 | B1 |
| B3 | Imprimerie ★ | Université | A3 | moyenne | Ouvre l'atelier d'imprimerie : des livres à vendre ; recherches 25 % plus rapides | A1 |
| C1 | Navigation maritime et fluviale | Chantier naval | rien | moyenne | Ouvre le navire marchand : 5 fois la charge d'une caravane | A2 |
| C2 | Poudre et artillerie | Arsenal | rien | grande | Ouvre la bombarde : portée × 2 et murs de pierre percés | A3 |
| D1 | Collier d'épaule ★ | Domaine seigneurial | Animaux de trait (Âge II) | petite | Charge des chariots × 2 | B1 |
| E1 | Arbalète | Château fort | rien | moyenne | Ouvre l'arbalétrier : 2 fois plus de dégâts aux soldats en armure | E2 |
| E2 | Protections défensives | Forge | A3 | moyenne | Soldats + 50 % de points de vie ; ouvre le chevalier | A3 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Bâtiment administratif | Centre administratif (III) | rien | Bâtiment principal |
| Marché | Âge III | rien | Hérité de l'Âge III, il se transforme en Grande Halle |
| Forge | Âge III | rien | Fait le fer, les outils et les armes |
| Domaine seigneurial | neuf | rien | Recherches agricoles ; dirige la zone agricole qui l'entoure |
| Atelier | neuf | A1 | Transforme les matières en biens à vendre |
| Grande Halle | neuf | Marché + A2 | Monument du commerce, un seul par ville : foires, commandes et zone commerciale |
| Moulin | Grenier (III) | B2 | Eau ou vent à la place des bras ; monument de la zone agricole |
| Atelier d'imprimerie ★ | neuf | B3 | Produit des livres |
| Chantier naval | neuf | A4 | Navires de mer et de fleuve |
| Arsenal | neuf | A3 | Armes, poudre et canons |
| Université ★ | neuf | A4 | Recherches du savoir |
| Château fort | neuf | A3 + A4 | Tient une région et abrite ses habitants |

### Zones et monuments

- **Agricole :** Moulin.
- **Résidentielle :** Bâtiment administratif.
- **Commerciale :** Grande Halle. **Cette zone s'ouvre ici.** Demande : Grande Halle. Fonction nouvelle : commandes.

### Passage à l'Âge V

**Obligatoire**
- Artisanat urbain, réseaux marchands et métallurgie connus.
- Grande Halle et bâtiment administratif.
- Commerce bénéficiaire.

**Au choix, 2 sur 4**
- Imprimerie.
- Navigation et chantier naval.
- Poudre et artillerie.
- Un moulin en service.

**Recherche de passage :** 8 unités, 4 jours, à : Bâtiment administratif.

## Âge V : Renaissance

Les villes sont riches, les livres circulent, les navires partent au loin.

**Bâtiment principal :** Hôtel de ville. **Unité de coût :** 300 pièces + 150 fer.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Sciences | Hôtel de ville | rien | moyenne | Gisements de charbon marqués sur la carte ; ouvre la fonderie : production de fer × 2 | A3 |
| A2 | Mécanismes | Hôtel de ville | rien | moyenne | Production des ateliers + 50 % | A3 |
| A3 | Production manufacturière | Hôtel de ville | rien | grande | Ouvre la manufacture et la zone industrielle : 10 ouvriers produisent comme 20 artisans | A2 |
| A4 | Rotation des cultures ★ | Hôtel de ville | rien | moyenne | Plus de jachère : récolte + 25 % sur la même terre, des paysans peuvent changer de métier | A3 |
| B1 | Cartographie | Hôtel de ville | rien | moyenne | Ouvre l'explorateur : il révèle des régions entières et leurs ports | B2 |
| B2 | Construction navale | Grand arsenal naval | B1, Navigation maritime et fluviale (Âge IV) | grande | Ouvre le galion : charge × 3 et commerce lointain | B1, D1 |
| B3 | Métiers à tisser améliorés ★ | Manufacture de tissus | rien | moyenne | Production de tissus × 2 | B2 |
| C1 | Administration | Hôtel de ville | rien | moyenne | 2 chantiers de plus en même temps ; ouvre l'intendance | C2 |
| C2 | Fiscalité | Intendance | Lois et fiscalité (Âge III) | moyenne | Impôts + 50 % | C3 |
| C3 | Banque et crédit ★ | Banque | rien | moyenne | Ouvre l'emprunt : 3 mois de revenus disponibles tout de suite | C2 |
| D1 | Navigation | Grand arsenal naval | Navigation maritime et fluviale (Âge IV) | petite | Navires 50 % plus rapides | B2 |
| D2 | Immeubles de brique ★ | Hôtel de ville | rien | moyenne | Habitants par maison + 50 %, l'incendie ne passe plus d'une maison à l'autre | A3 |
| E1 | Armes à feu | Manufacture d'armes | Poudre et artillerie (Âge IV) | moyenne | Ouvre le mousquetaire : 2 fois les dégâts d'un arbalétrier | E2 |
| E2 | Artillerie | Fonderie d'artillerie | Poudre et artillerie (Âge IV) | moyenne | Ouvre le canon mobile, 2 fois plus rapide à déplacer que la bombarde | E1 |
| E3 | Fortification bastionnée ★ | Hôtel de ville | E2 | grande | Ouvre la forteresse : 3 fois plus résistante au canon qu'un château | E2 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Hôtel de ville ★ | Bâtiment administratif (IV) | rien | Bâtiment principal |
| Fonderie royale | Forge (IV) | A1 | Produit le fer en grand |
| Manufacture royale | Atelier (IV) | A2 + A3 | Production en grand |
| Manufacture de tissus ★ | neuf | A3 | Tissus à vendre |
| Grand arsenal naval | Chantier naval (IV) | rien | Grands navires |
| Intendance ★ | neuf | C1 | Impôts et chantiers |
| Banque ★ | neuf | rien | Prêts et trésor |
| Manufacture d'armes | neuf | A3 | Armes à feu |
| Fonderie d'artillerie | Arsenal (IV) | Fonderie royale | Canons et mortiers |
| Forteresse bastionnée | Château fort (IV) | E3 | Résiste au canon |

### Zones et monuments

- **Agricole :** Ferme royale ★.
- **Résidentielle :** Hôtel de ville.
- **Commerciale :** Bourse ★. Fonction nouvelle : contrats.
- **Industrielle :** Manufacture royale. **Cette zone s'ouvre ici.** Demande : Manufacture royale.

### Passage à l'Âge VI

**Obligatoire**
- Sciences, mécanismes et production manufacturière connus.
- Manufacture royale, fer produit et charbon assuré : un gisement trouvé, ou un contrat signé à la Bourse.
- Moins de la moitié des travailleurs aux champs ★ (A4 aide beaucoup).

**Au choix, 2 sur 4**
- Trésor de 12 mois de dépenses ★.
- Cartographie, galion et commerce lointain.
- Administration et fiscalité.
- Production régulière de tissus.

**Recherche de passage :** 8 unités, 4 jours, à : Hôtel de ville.

## Âge VI : Révolution industrielle

Le charbon est là, les manufactures aussi. Il manque la force pour les faire tourner.

**Bâtiment principal :** Préfecture. **Unité de coût :** 500 pièces + 250 fer.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Machine à vapeur | Préfecture | rien | grande | Production des mines et manufactures × 2 ; ouvre la mine de charbon | A2, B1 |
| A2 | Sidérurgie | Usine sidérurgique | rien | moyenne | Ouvre l'acier : bâtiments et machines + 50 % de points de vie | B1 |
| A3 | Machines-outils | Usine mécanique | rien | moyenne | Production des usines + 50 % | A4 |
| A4 | Standardisation | Usine mécanique | A3 | moyenne | Usines, trains et armes 30 % moins chers | A3 |
| A5 | Moteur thermique | Usine mécanique | A3 | grande | Ouvre le camion : 4 fois la charge d'un chariot, sans rails ; ouvre le puits | B1 |
| B1 | Rails et locomotives | Gare | rien | moyenne | Ouvre le train : 1 train transporte comme 20 chariots | A2 |
| B2 | Télégraphe | Centre de transmissions | rien | moyenne | Ouvre la zone de bureaux ; prix de toutes les villes visibles, ventes + 25 % | B1 |
| C1 | Antisepsie | Hôpital | rien | moyenne | Malades et blessés guéris 2 fois plus vite | C2 |
| C2 | Fortifications et réserve | Fort moderne | rien | moyenne | Ouvre la mobilisation : 1 habitant sur 20 prend les armes en cas d'alerte | E1 |
| D1 | Engrais ★ | Usine mécanique | rien | moyenne | Récolte + 25 %, même sur les terres pauvres | A5 |
| D2 | Enseignement public ★ | École publique | rien | moyenne | Production des travailleurs formés + 25 % | A3 |
| D3 | Logement ouvrier ★ | Préfecture | rien | moyenne | Ouvre la densité moyenne, avec les quartiers ouvriers : habitants par lot × 2 | A2 |
| E1 | Armes à répétition | Manufacture d'armes | Armes à feu (Âge V) | moyenne | Cadence de tir × 2 | C2 |
| E2 | Artillerie rayée | Manufacture d'armes | Artillerie (Âge V) | moyenne | Portée des canons + 50 % | E1 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Préfecture ★ | Hôtel de ville (V) | rien | Bâtiment principal |
| Mine de charbon | neuf | A1 | Alimente les machines ; se bâtit sur un gisement, ou devient un dépôt livré par contrat |
| Centrale électrique ★ | neuf | A1 + Mine de charbon | Éclaire la ville et fait tourner les usines |
| Usine sidérurgique | Manufacture royale (V) | A1 + Mine de charbon | Un haut fourneau qui fait la fonte, puis l'acier avec A2 |
| Usine mécanique | neuf | A1 | Machines et recherches |
| Puits de pétrole ★ | neuf | A5 | Carburant ; se bâtit sur un gisement, ou devient un dépôt livré par contrat |
| Gare | neuf | A1 + A2 | Trains de marchandises et de voyageurs |
| Centre de transmissions | neuf | rien | Télégraphe et téléphone |
| Hôpital | neuf | rien | Soigne la population et les blessés |
| École publique ★ | neuf | rien | Forme les travailleurs |
| Commissariat ★ | neuf | rien | Départ de la police : arrête les voleurs, patrouille |
| Caserne de pompiers ★ | neuf | rien | Départ des pompiers : éteint les incendies |
| Décharge ★ | neuf | rien | Départ des éboueurs : reçoit les ordures de la ville |
| Fort moderne | Forteresse bastionnée (V) | A2 | Défend la région |
| Manufacture d'armes | Âge V | A2 | Fusils et canons |

### Zones et monuments

- **Agricole :** Halle aux grains ★.
- **Résidentielle :** Préfecture.
- **Commerciale :** Grand magasin ★. Fonction nouvelle : rayons.
- **Industrielle :** Usine sidérurgique.
- **Bureaux :** Centre de transmissions. **Cette zone s'ouvre ici.** Demande : Centre de transmissions + B2.

### Équipes dirigées

Les civils sont autonomes. Le joueur dirige : pompiers, police, hôpital, éboueurs, militaires, ouvriers des travaux publics. Détail en partie 4.

### Passage à l'Âge VII

**Obligatoire**
- Moteur thermique, machines-outils et standardisation connus.
- Usine sidérurgique, usine mécanique, gare et centrale électrique.
- Acier et pétrole livrés sans rupture.

**Au choix, 2 sur 4**
- Télégraphe.
- Antisepsie et hôpital.
- Deux villes reliées par le train.
- Fort moderne et armée de réserve.

**Recherche de passage :** 8 unités, 5 jours, à : Préfecture.

## Âge VII : Ère moderne

Moteurs, acier et pétrole ont changé la ville. Il faut maintenant tout coordonner à distance.

**Bâtiment principal :** Centre de contrôle. **Unité de coût :** 800 billets + 400 acier.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Radio | Centre de contrôle | rien | moyenne | Champ de vision de toutes les unités + 50 % | A2, C1 |
| A2 | Radar | Poste radar | rien | moyenne | Attaques et tempêtes vues 1 jour à l'avance | B2 |
| A3 | Logistique à grande échelle | Centre logistique | rien | moyenne | Ouvre le stock commun : tous les entrepôts partagent leurs ressources, 0 trajet entre eux | A4 |
| A4 | Carburants | Dépôt de carburant | rien | petite | Véhicules 50 % plus rapides | D1 |
| A5 | Physique nucléaire ★ | Institut de recherche nucléaire | rien | grande | Gisements d'uranium marqués sur la carte ; ouvre le programme nucléaire | A1 |
| B1 | Production standardisée | Usine de moteurs | rien | moyenne | Production de toutes les usines + 50 % | A3 |
| B2 | Aviation | Base aérienne | Usine d'avions | grande | Ouvre le chasseur et l'avion de transport, qui passent au-dessus de tout | A2 |
| C1 | Transmissions | Centre radio | rien | moyenne | Renforts, secours et pompiers 2 fois plus rapides | A1 |
| D1 | Tracteur ★ | Usine de moteurs | rien | moyenne | 1 agriculteur fait le travail de 3 | A4 |
| D2 | Béton armé ★ | Centre de contrôle | rien | moyenne | Ouvre la haute densité : immeubles de 8 étages, habitants par lot × 2 | B1 |
| D3 | Antibiotiques ★ | Hôpital | rien | moyenne | Ouvre l'opération : les blessés graves sont sauvés et reprennent le travail | C1 |
| E1 | Blindage et chenilles | Usine de chars | rien | grande | Ouvre le char : il traverse les tranchées et protège l'infanterie | B1 |
| E2 | Sous-marins | Port militaire | rien | moyenne | Ouvre le sous-marin, invisible sans radar | A2 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Centre de contrôle | Préfecture (VI) | rien | Bâtiment principal |
| Poste radar | neuf | A1 | Voit venir les avions et les tempêtes |
| Centre logistique | neuf | rien | Gère les stocks |
| Dépôt de carburant | neuf | rien | Ravitaille les véhicules |
| Usine de moteurs | Usine sidérurgique (VI) | A4 | Moteurs de camions, de chars et d'avions |
| Hôpital | Âge VI | rien | Hérité de l'Âge VI |
| Institut de recherche nucléaire ★ | neuf | A1 | Recherche sur l'atome |
| Usine d'avions | neuf | B1 | Avions civils et militaires |
| Base aérienne | neuf | A4 | Accueille les avions |
| Centre radio | Centre de transmissions (VI) | A1 | Informe et coordonne |
| Usine de chars | Manufacture d'armes (VI) | Usine de moteurs | Blindés |
| Port militaire | Grand arsenal naval (V) | rien | Navires et sous-marins |

### Zones et monuments

- **Agricole :** Ferme mécanisée ★.
- **Résidentielle :** Centre de contrôle.
- **Commerciale :** Palais des expositions ★. Fonction nouvelle : exposition universelle.
- **Industrielle :** Usine de moteurs.
- **Bureaux :** Centre radio.

### Passage à l'Âge VIII

**Obligatoire**
- Radio, radar et logistique à grande échelle connus.
- Poste radar, usine de moteurs et hôpital.
- Programme de recherche nucléaire ★ et uranium assuré, par un gisement ou par un contrat. Aucune arme n'est demandée.

**Au choix, 2 sur 4**
- Production standardisée et usine d'avions.
- Transmissions et centre radio.
- Antibiotiques à l'hôpital ★.
- Un port militaire et ses sous-marins.

**Recherche de passage :** 8 unités, 5 jours, à : Centre de contrôle.

## Âge VIII : Ère atomique

L'atome est compris, l'électronique arrive. Deux courses commencent : l'énergie nucléaire et l'espace.

**Bâtiment principal :** Centre de gouvernement. **Unité de coût :** 1 200 billets + 500 acier.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Transistors | Centre de recherche informatique | rien | moyenne | Ouvre les appareils électroniques : un bien qui se vend 3 fois plus cher que les autres | A2 |
| A2 | Circuits intégrés | Centre de recherche informatique | A1 | moyenne | Ouvre l'usine de semi-conducteurs ; appareils électroniques 50 % moins chers à produire | B3 |
| A3 | Microprocesseurs | Centre de recherche informatique | A2 | grande | Ouvre les bureaux informatisés : revenus des bureaux + 50 % | C3 |
| A4 | Réseau électrique interconnecté ★ | Centrale électrique | rien | moyenne | Les centrales s'entraident : une panne ne coupe plus aucun quartier, électricité + 25 % | B1 |
| B1 | Fission contrôlée ★ | Centre de gouvernement | Physique nucléaire (Âge VII) | grande | Ouvre la centrale nucléaire : 1 en remplace 5 | A4 |
| B2 | Sûreté nucléaire ★ | Centrale nucléaire civile | rien | moyenne | Réacteurs à pleine puissance : électricité nucléaire + 50 % | B1 |
| B3 | Affinage du silicium ★ | Usine de semi-conducteurs | rien | moyenne | Production de silicium × 2 | A2 |
| C1 | Fusées ★ | Centre de gouvernement | rien | grande | Ouvre la base de lancement | C2 |
| C2 | Satellites ★ | Base de lancement | A1 | grande | Carte entière visible, météo connue 5 jours à l'avance | D1 |
| C3 | Réseaux expérimentaux | Centre de recherche informatique | A3 | moyenne | 2 centres reliés travaillent ensemble : recherches 33 % plus rapides | A3 |
| D1 | Semences modernes ★ | Coopérative agricole | rien | moyenne | Récolte × 2 : moitié moins de champs pour la même ville | C2 |
| D2 | Avion à réaction ★ | Base aérienne | Aviation (Âge VII) | moyenne | Transport aérien 2 fois plus rapide ; ouvre les vols de voyageurs | E1 |
| D3 | Préfabrication ★ | Centre de gouvernement | rien | moyenne | Immeubles construits 2 fois plus vite, 50 % d'habitants en plus par lot | A4 |
| E1 | Missiles guidés ★ | Base aérienne | A1, Aviation (Âge VII) | grande | Portée des avions et des défenses × 3 | E2 |
| E2 | Systèmes embarqués | Centre radar | A2 | moyenne | Précision des unités motorisées + 50 % | E1 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Centre de gouvernement ★ | Centre de contrôle (VII) | rien | Bâtiment principal |
| Centre de recherche informatique ★ | Centre radio (VII) | rien | Électronique et calcul |
| Centrale électrique ★ | Âge VI | rien | Passe du charbon au pétrole et au gaz |
| Centrale nucléaire civile | neuf | B1 | Remplace 5 centrales classiques |
| Usine de semi-conducteurs ★ | Usine de moteurs (VII) | A2 | Produit le silicium ; demande des terres rares, par gisement ou par contrat |
| Base de lancement ★ | neuf | C1 | Fusées et satellites |
| Coopérative agricole ★ | Ferme mécanisée (VII) | rien | Recherches agricoles |
| Centre radar | Poste radar (VII) | rien | Surveille tout le territoire |
| Base aérienne | Âge VII | rien | Avions à réaction et missiles |

### Zones et monuments

- **Agricole :** Coopérative agricole.
- **Résidentielle :** Centre de gouvernement.
- **Commerciale :** Centre commercial ★. Fonction nouvelle : visiteurs.
- **Industrielle :** Usine de semi-conducteurs.
- **Bureaux :** Centre de recherche informatique.

### Passage à l'Âge IX

**Obligatoire**
- Transistors, circuits intégrés et microprocesseurs connus.
- Centre de recherche informatique ★ et usine de semi-conducteurs.
- Aucune coupure d'électricité pendant la recherche de passage (A4 aide beaucoup).

**Au choix, 2 sur 4**
- Réseaux expérimentaux.
- Un satellite en orbite ★.
- Une centrale nucléaire civile sans incident.
- Silicium et terres rares livrés régulièrement, par gisement ou par contrat.

**Recherche de passage :** 8 unités, 5 jours, à : Centre de gouvernement.

## Âge IX : Ère numérique

Tout est relié. La ville produit des données autant que des objets.

**Bâtiment principal :** Centre de gestion urbaine. **Unité de coût :** 2 000 billets + 800 silicium.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | IA industrielle | Centre de calcul IA | rien | grande | Chaque usine tourne avec 2 fois moins de personnel | A2 |
| A2 | IA embarquée | Centre de robotique | rien | grande | Ouvre les robots et l'usine robotisée, qui tourne la nuit : production × 2 | A1 |
| A3 | Lanceur réutilisable ★ | Centre de lancement | Fusées (Âge VIII) | grande | Un lancement coûte 5 fois moins cher | B2 |
| A4 | Informatique en nuage ★ | Centre de données | rien | moyenne | Chaque administration sert 2 fois plus d'habitants | B1 |
| B1 | Cryptographie et segmentation | Laboratoire de cybersécurité | rien | moyenne | Ouvre les paiements en ligne : ventes + 50 % ; une cyberattaque se répare en 1 jour au lieu de 5 | A4 |
| B2 | Positionnement par satellites | Centre de gestion urbaine | Satellites (Âge VIII) | moyenne | Livraisons et secours 25 % plus rapides, partout sur la carte | D2 |
| C1 | Batteries ★ | Usine de batteries | rien | moyenne | Ouvre les toits solaires : chaque bâtiment fait sa propre électricité, jour et nuit | D2 |
| C2 | Diplomatie spatiale ★ ◆ | Centre de gestion urbaine | rien | moyenne | Ouvre l'agence commune : la moitié du coût des missions payée par l'allié | A3 |
| D1 | Agriculture de précision ★ | Centre de données | rien | moyenne | Des robots font la moitié du travail des champs, avec 2 fois moins d'eau | B2 |
| D2 | IA logistique | Centre de calcul IA | rien | moyenne | Ouvre le camion autonome : il roule jour et nuit, 2 fois plus de livraisons | B2, C1 |
| D3 | Bâtiments imprimés ★ | Centre de robotique | rien | moyenne | Construction 3 fois plus rapide | A2 |
| D4 | IA scientifique | Centre de calcul IA | rien | grande | 3 recherches en même temps | A4 |
| D5 | IA médicale | Centre de calcul IA | rien | moyenne | Chaque hôpital soigne 2 fois plus de patients | A4 |
| E1 | Drones ★ | Centre de robotique | A2 | moyenne | Ouvre le drone : il éclaire et frappe sans pilote | E2 |
| E2 | Commandement assisté | Centre de cyberdéfense | rien | moyenne | Unités proches : elles visent ensemble, dégâts + 25 % | E1 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Centre de gestion urbaine | Centre de gouvernement (VIII) | rien | Bâtiment principal |
| Centre de calcul IA | neuf | rien | Entraîne les intelligences artificielles |
| Centre de données | Centre de recherche informatique (VIII) | rien | Héberge les services en ligne |
| Centre de robotique | neuf | A1 | Conçoit les robots |
| Usine robotisée | Usine de semi-conducteurs (VIII) | A2 | Produit jour et nuit |
| Centre de lancement ★ | Base de lancement (VIII) | rien | Lanceurs lourds |
| Laboratoire de cybersécurité | neuf | rien | Protège les réseaux |
| Usine de batteries ★ | neuf | rien | Batteries ; demande lithium, cobalt et nickel, par gisement ou par contrat |
| Agence spatiale commune ★ ◆ | neuf | C2 | Programme partagé avec un allié |
| Centre de cyberdéfense | neuf | rien | Opérations militaires |

### Zones et monuments

- **Agricole :** Ferme verticale ★.
- **Résidentielle :** Centre de gestion urbaine.
- **Commerciale :** Marché numérique ★. Fonction nouvelle : achat automatique.
- **Industrielle :** Usine robotisée.
- **Bureaux :** Centre de données.

### Passage à l'Âge X

**Obligatoire**
- IA industrielle et IA embarquée connues.
- Centre de robotique, usine robotisée et centre de données.
- Trois lancements réussis avec un lanceur réutilisable ★.
- À rattraper si ce n'est pas fait : Fusées (Âge VIII).

**Au choix, 2 sur 4**
- Une cyberattaque repoussée ★ (exercice lancé par le joueur).
- Un système de positionnement.
- Un accord spatial avec une autre civilisation ★ ◆.
- Lithium, cobalt et nickel livrés, par gisement ou par contrat.

**Recherche de passage :** 8 unités, 6 jours, à : Centre de gestion urbaine.

## Âge X : Exploitation spatiale

Aller dans l'espace ne coûte plus une fortune. Il faut maintenant y travailler. Technologies plausibles.

**Bâtiment principal :** Centre spatial. **Unité de coût :** 3 000 crédits + 1 000 silicium.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Exploration | Centre spatial | rien | moyenne | Ouvre la sonde : elle révèle les gisements d'un monde entier | A2 |
| A2 | Extraction | Base lunaire | rien | grande | Ouvre la mine d'astéroïdes : 1 mine donne autant de métal que 10 sur Terre | B1 |
| A3 | Énergie spatiale | Centre spatial | A1 | moyenne | Ouvre le réacteur : 3 fois l'énergie des panneaux, même pendant la nuit lunaire | A4 |
| A4 | Habitats | Habitat orbital | rien | moyenne | 12 astronautes par habitat au lieu de 4, la moitié de l'air et de l'eau recyclée | C1 |
| A5 | Logistique orbitale | Port orbital | rien | moyenne | Charge des cargos × 2 | C3 |
| B1 | Métallurgie spatiale | Usine de composants | rien | moyenne | Bases spatiales 50 % moins chères, bâties avec les matériaux trouvés sur place | A2 |
| B2 | Assemblage en orbite | Chantier naval orbital | rien | moyenne | Ouvre le vaisseau interplanétaire ; vaisseaux construits 2 fois plus vite | A5 |
| C1 | Cultures sous serre ★ | Serre | rien | moyenne | 1 serre nourrit 20 personnes au lieu de 5 | A4 |
| C2 | Médecine spatiale ★ | Module médical | rien | moyenne | Séjours hors Terre 2 fois plus longs | A4 |
| C3 | Carburant local ★ | Raffinerie | rien | moyenne | Trajets entre mondes 50 % moins chers | A5 |
| D1 | Robotique | Base lunaire | rien | moyenne | Ouvre le robot constructeur : il bâtit sans astronaute | D2 |
| D2 | Informatique spatiale | Centre spatial | A1 | moyenne | Un opérateur dirige 3 robots au lieu de 1 | D1 |
| E1 | Protection orbitale ★ | Port orbital | rien | moyenne | Ouvre le vaisseau de garde : débris et attaques arrêtés avant l'impact | A5 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Centre spatial | Centre de gestion urbaine (IX) | rien | Bâtiment principal |
| Base lunaire | neuf | A1 | Premier lieu de vie hors Terre : loge 8 astronautes |
| Mine d'astéroïdes | neuf | A2 | Métal pour les alliages |
| Réacteur nucléaire spatial | neuf | A3 | Énergie loin du Soleil |
| Habitat orbital | neuf | A1 | Loge 4 astronautes |
| Port orbital | neuf | A1 | Accueille les vaisseaux |
| Usine de composants | neuf | Base lunaire | Fait les alliages et les pièces sur place |
| Chantier naval orbital | neuf | Port orbital + B1 | Construit les vaisseaux en orbite |
| Serre | neuf | Base lunaire | Nourriture hors Terre |
| Module médical | neuf | Habitat orbital | Soigne en orbite |
| Raffinerie | neuf | A2 | Transforme la glace en carburant |

### Monuments d'un nouveau monde

La ville de départ garde ses monuments de l'Âge IX.

- **Agricole :** Serre.
- **Résidentielle :** Base lunaire.
- **Commerciale :** Marché colonial ★. Fonction nouvelle : échanges entre mondes.
- **Industrielle :** Usine de composants.
- **Bureaux :** Contrôle de mission ★.

### Passage à l'Âge XI

**Obligatoire**
- Trois mondes cartographiés et une mine hors Terre.
- Matériaux produits sur place et énergie durable dans l'espace.
- Cinq vaisseaux de transport, un port et un chantier en orbite.
- Un habitat occupé qui produit la moitié de ce qu'il consomme.

**Au choix, 2 sur 4**
- Une serre en production.
- Un vaisseau interplanétaire assemblé en orbite.
- Un module médical.
- Une raffinerie de carburant.

**Recherche de passage :** 8 unités, 6 jours, à : Centre spatial.

## Âge XI : Colonisation planétaire

Des gens ne viennent plus travailler hors de la Terre : ils viennent y vivre. Technologies plausibles ou spéculatives.

**Bâtiment principal :** Centre administratif planétaire. **Unité de coût :** 5 000 crédits + 2 000 alliages.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Voûtes pressurisées ★ | Centre administratif planétaire | rien | grande | Ouvre le dôme urbain : 500 habitants, comme 10 habitats | A2 |
| A2 | Industrie locale ★ | Complexe industriel | rien | grande | Construction hors Terre 75 % moins chère | A1, A4 |
| A3 | Cultures en étages ★ | Ferme verticale | rien | moyenne | Récolte sous abri × 4 | B2 |
| A4 | Robots bâtisseurs lourds ★ | Complexe industriel | rien | moyenne | Chantiers 3 fois plus rapides | A2 |
| A5 | Propulsion avancée ★ | Laboratoire de propulsion | rien | grande | Trajets entre mondes 2 fois plus rapides ; ouvre la sonde interstellaire | C2 |
| A6 | Terraformation | Centre de terraformation | rien | grande | Ouvre les champs en plein air sur ce monde, après une longue attente | A3 |
| B1 | Enseignement colonial ★ | Université | rien | moyenne | Ouvre la recherche sur ce monde, sans passer par la Terre | A5 |
| B2 | Recyclage complet ★ | Réservoir | rien | moyenne | Une colonie tient 25 jours sans ravitaillement au lieu de 5 | A3 |
| C1 | Gouvernement planétaire ★ | Centre administratif planétaire | rien | moyenne | Production + 25 % ; chaque monde dirige seul ses chantiers | C2 |
| C2 | Lignes interplanétaires ★ | Terminal de passagers | rien | moyenne | Ouvre la ligne régulière : colons et marchandises circulent sans ordre du joueur, arrivées × 2 | A5 |
| D1 | Prévision des tempêtes ★ | Centre de terraformation | rien | moyenne | Tempêtes connues 3 jours à l'avance : les colons s'abritent à temps | A6 |
| D2 | Médecine coloniale ★ | Hôpital | rien | moyenne | Naissances hors Terre + 50 % | A1 |
| E1 | Garde planétaire ★ | Centre de sécurité | rien | moyenne | Ouvre la patrouille : un incident de sécurité réglé 2 fois plus vite | C1 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Centre administratif planétaire | Base lunaire (X) | rien | Bâtiment principal de chaque monde |
| Habitat pressurisé | neuf | rien | Loge 50 colons |
| Dôme urbain | neuf | A1 | Un quartier à l'air libre sous une voûte |
| Complexe industriel | Usine de composants (X) | rien | Fait des composants avec les matériaux locaux |
| Ferme verticale | Serre (X) | rien | Nourriture sous abri |
| Laboratoire de propulsion ★ | Contrôle de mission (X) | A2 | Prépare le voyage vers d'autres étoiles |
| Centre de terraformation | neuf | A3 | Change l'atmosphère, lentement |
| Université | neuf | rien | Forme et cherche sur place |
| Réservoir | neuf | rien | Eau et air de secours |
| Hôpital | neuf | rien | Soigne les colons |
| Terminal de passagers | neuf | rien | Relie les mondes |
| Centre de sécurité | neuf | rien | Protège la colonie |

### Monuments d'un nouveau monde

La ville de départ garde ses monuments de l'Âge IX.

- **Agricole :** Ferme verticale.
- **Résidentielle :** Centre administratif planétaire.
- **Commerciale :** Marché colonial ★.
- **Industrielle :** Complexe industriel.
- **Bureaux :** Laboratoire de propulsion.

### Passage à l'Âge XII

**Obligatoire**
- Trois colonies permanentes.
- Industrie, énergie, agriculture, transports et robots dans ces colonies.
- Un dôme habitable durablement.
- Une sonde interstellaire partie.

**Au choix, 2 sur 4**
- Une université hors Terre.
- Une colonie avec 25 jours de réserves.
- Un gouvernement planétaire et une population satisfaite.
- Deux mondes reliés par une ligne régulière.

**Recherche de passage :** 8 unités, 8 jours, à : Centre administratif planétaire.

## Âge XII : Ère interstellaire

La sonde a trouvé d'autres mondes. Il faut maintenant y envoyer des gens. Technologies spéculatives ; la branche F est de la fiction.

**Bâtiment principal :** Commandement de système. **Unité de coût :** 8 000 crédits + 4 000 composants.

### Évolutions

| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |
|---|---|---|---|---|---|---|
| A1 | Fusion nucléaire | Commandement de système | rien | grande | Énergie × 5 ; ouvre le chantier naval interstellaire | A2 |
| A2 | Propulsion nucléaire électrique | Station orbitale interstellaire | rien | moyenne | Trajets dans le système 2 fois plus rapides | A1 |
| A3 | Vaisseau de génération ★ | Chantier naval interstellaire | rien | grande | Ouvre le vaisseau-monde : 1 000 colons vivent à bord pendant le voyage | C1 |
| A4 | Structures géantes ★ | Usine de structures | rien | moyenne | Vaisseaux et stations 50 % moins chers | A3 |
| B1 | Voile propulsée par laser | Observatoire interstellaire | rien | moyenne | Ouvre la sonde rapide : elle révèle un système voisin et ses mondes habitables | A3 |
| B2 | Science à distance ★ | Avant-poste scientifique | rien | moyenne | Ouvre une recherche en même temps de plus par système exploré, 3 au plus | B1 |
| C1 | Écosystèmes fermés ★ | Station orbitale interstellaire | rien | moyenne | Vaisseaux et colonies se nourrissent à 100 % | A3 |
| C2 | Fondation autonome ★ | Base de colonisation | rien | moyenne | Une nouvelle colonie commence avec 5 bâtiments déjà debout | C1 |
| D1 | Convois interstellaires ★ | Station orbitale interstellaire | A3 | moyenne | Ouvre la route entre étoiles : chaque système relié rapporte 25 % de plus | A2 |
| E1 | Escorte ★ | Chantier naval interstellaire | rien | moyenne | Ouvre l'escorteur : les convois passent les zones dangereuses | D1 |
| F1 | Antimatière | Observatoire interstellaire | A1 | grande | Voyages entre étoiles 2 fois plus courts | A3 |
| F2 | Trous de ver artificiels (fiction) | Observatoire interstellaire | F1 | grande | Ouvre le passage immédiat entre deux systèmes reliés | D1 |

### Bâtiments

| Bâtiment | Vient de | Demande | À quoi il sert |
|---|---|---|---|
| Commandement de système | Centre spatial (X) | rien | Bâtiment principal |
| Station orbitale interstellaire | Port orbital (X) | rien | Départ des grands voyages |
| Usine de structures | Complexe industriel (XI) | rien | Pièces géantes |
| Chantier naval interstellaire | Chantier naval orbital (X) | A1 | Vaisseaux interstellaires |
| Observatoire interstellaire | Laboratoire de propulsion (XI) | rien | Étudie les autres étoiles |
| Base de débarquement | neuf | A3 | Premier camp sur un nouveau monde |
| Base de colonisation | neuf | Base de débarquement | Le camp devient une ville |
| Avant-poste scientifique | neuf | B1 | Recherche dans un autre système |

### Monuments d'un nouveau monde

La ville de départ garde ses monuments de l'Âge IX.

- **Agricole :** Arche des semences ★.
- **Résidentielle :** Centre administratif planétaire.
- **Commerciale :** Marché colonial ★.
- **Industrielle :** Usine de structures.
- **Bureaux :** Observatoire interstellaire.

### Fin de partie

L'Âge XII n'a pas de passage. Une seule de ces sept victoires suffit (seuils proposés ★).

| Victoire | Condition |
|---|---|
| Expansion | Une ville permanente dans 3 systèmes |
| Science | 5 systèmes étudiés et un avant-poste dans chacun |
| Économie | 4 routes entre étoiles bénéficiaires |
| Industrie | Un vaisseau-monde construit entièrement hors de la Terre |
| Fédération ◆ | Toutes les civilisations encore présentes alliées |
| Technologie | Toutes les évolutions des branches A à D recherchées |
| Conquête ◆ | Tous les centres principaux adverses pris |

## 4. Du contrôle individuel au zonage

Validé par le propriétaire le 24 décembre 2026 : l'ordre des zones, les monuments et leurs pouvoirs, les équipes, le geste « S'installer », la transformation rue par rue et les fonctions du marché. Les nombres restent à essayer.

**Quand chaque zone s'ouvre**

| Zone | Âge | Demande | Pourquoi |
|---|---|---|---|
| Agricole | III | Grenier | Trop de champs à poser un par un |
| Résidentielle | III | Centre administratif + A2 | Des dizaines de maisons à placer |
| Commerciale | IV | Grande Halle | Les villes marchandes et leurs foires |
| Industrielle | V | Manufacture royale | Les manufactures remplacent les ateliers |
| Bureaux | VI | Centre de transmissions + B2 | Le télégraphe permet de diriger loin de l'usine |

**Ce qui pousse tout seul, ce qui se pose à la main**

La règle : l'ouvrage fait la matière, la zone fait les biens. Exception : un bâtiment où l'on recherche se pose toujours à la main, même s'il fait des biens (manufacture de tissus, imprimerie).

| Dans les zones, tout seul | À la main, par le joueur |
|---|---|
| Maisons, puis immeubles | Bâtiment principal et monuments |
| Champs et fermes | Ce qui produit une matière : mines, fonderies, puits, centrales |
| Boutiques et marchands | Les lieux de recherche |
| Ateliers et petites usines, qui font les biens à vendre | Transports : gares, ports, bases |
| Bureaux | Services publics et défense |

Quartier résidentiel (III), quartier ouvrier (VI) et complexe résidentiel (XII) sont l'aspect de la zone résidentielle à ces âges.

**Le monument de chaque zone, dans la ville de départ** (★ = nouvelle forme, absente des bâtiments)

| Âge | Agricole | Résidentielle | Commerciale | Industrielle | Bureaux |
|---|---|---|---|---|---|
| III | Grenier | Centre administratif |   |   |   |
| IV | Moulin | Bâtiment administratif | Grande Halle |   |   |
| V | Ferme royale ★ | Hôtel de ville | Bourse ★ | Manufacture royale |   |
| VI | Halle aux grains ★ | Préfecture | Grand magasin ★ | Usine sidérurgique | Centre de transmissions |
| VII | Ferme mécanisée ★ | Centre de contrôle | Palais des expositions ★ | Usine de moteurs | Centre radio |
| VIII | Coopérative agricole | Centre de gouvernement | Centre commercial ★ | Usine de semi-conducteurs | Centre de recherche informatique |
| IX | Ferme verticale ★ | Centre de gestion urbaine | Marché numérique ★ | Usine robotisée | Centre de données |

**Sur un nouveau monde, à partir de l'Âge X**

| Âge | Agricole | Résidentielle | Commerciale | Industrielle | Bureaux |
|---|---|---|---|---|---|
| X | Serre | Base lunaire | Marché colonial ★ | Usine de composants | Contrôle de mission ★ |
| XI | Ferme verticale | Centre administratif planétaire | Marché colonial ★ | Complexe industriel | Laboratoire de propulsion |
| XII | Arche des semences ★ | Centre administratif planétaire | Marché colonial ★ | Usine de structures | Observatoire interstellaire |

- Un seul monument par zone et par ville. Il se transforme sur place : le joueur n'a pas de nouvel emplacement à trouver.
- La ville de départ garde ses monuments de l'Âge IX. Un marché ne devient pas un port en orbite.
- Une forme ★ arrive avec le passage d'âge. Les autres arrivent quand le bâtiment de ce nom est permis dans son âge.

**Le pouvoir de chaque monument** (lancé par le joueur, puis 15 jours d'attente)

| Zone | Pouvoir | Effet |
|---|---|---|
| Agricole | Grande moisson | Tous les champs sont récoltés tout de suite |
| Résidentielle | Appel aux familles | Arrivées × 2 pendant 5 jours |
| Commerciale | Foire | Ventes × 2 pendant 5 jours ; les caravanes de toutes les villes connues arrivent |
| Industrielle | Grande commande | Production × 2 pendant 5 jours, mais 2 fois plus de matières utilisées |
| Bureaux | Grand projet | La prochaine recherche prend 2 fois moins de temps |

**Comment une zone vit**
1. Le joueur trace la zone et la paie en la traçant : le prix du bâtiment pour chaque parcelle de terrain nu ★. Il ne pose plus ces bâtiments un par un.
2. Comme dans CITÉ, des bâtiments de son type y sortent de terre tout seuls, collés à la route et les uns aux autres, sur des parcelles tirées au sort : un toutes les 10 secondes dans chaque zone ★. Il n'y a plus rien à payer. Les arbres de la parcelle sont abattus ; la pierre et les baies se récoltent d'abord ★.
3. À la différence de CITÉ, un bâtiment vide ne sert à rien : une ferme ne produit pas, une boutique ne vend pas, une maison n'attire aucune famille. Les personnes sans ouvrage s'y installent et y travaillent d'elles-mêmes ; le joueur peut aussi y envoyer qui il veut (demandes du propriétaire, 27 décembre 2026).
4. À chaque âge, ses rues se transforment une par une.
5. Ce qui a été posé à la main reste. Une maison ou un champ pris dans le tracé change avec sa rue ★.
6. Démolir un bâtiment retire la zone sous lui : rien n'y repousse ★.

**« S'installer » : le travailleur devient habitant**
1. Le joueur sélectionne des travailleurs, puis fait un clic droit sur un bâtiment vide, ou dans la zone : ils se répartissent, un par bâtiment. Une personne barrée au-dessus d'un bâtiment dit qu'il attend quelqu'un.
2. Chacun marche jusqu'au sien, aide à le finir s'il est en chantier, puis change de tenue.
3. Il est alors habitant. Il garde son nom, son âge et sa famille. Il gagne un logement, un métier et, dès que la monnaie existe, un salaire.
4. Le joueur ne le dirige plus, mais peut cliquer dessus pour suivre sa vie.

- **Où il habite :** le paysan dans sa ferme, l'artisan et le marchand au-dessus de leur boutique. Avec la zone résidentielle, les gens habitent un quartier et vont travailler ailleurs.
- **Tout seul :** un travailleur sans rien à faire s'installe de lui-même dans un bâtiment vide après une demi-journée (1 minute). Il va là où l'on a le plus besoin de monde : une ferme habitée pour deux maisons, une boutique pour quatre maisons ou fermes ★. Ces départs s'arrêtent quand il ne reste que 8 travailleurs dirigés ★ : il reste toujours quelqu'un pour le bois et la pierre.
- **Pas d'erreur définitive ★ :** tant qu'il n'est pas arrivé, ou que sa maison n'est pas bâtie, un nouvel ordre annule l'installation. Pour un soldat, un clic droit sur une zone reste un simple déplacement.
- **Coup de main ★ (Âges III à V) :** 10 habitants reviennent sous les ordres du joueur pendant 2 jours, pour un chantier ou une attaque. Leur travail s'arrête pendant ce temps.
- **À l'Âge VI ★ :** les derniers travailleurs dirigés deviennent les ouvriers des travaux publics.

**Le marché, cœur de la ville**

Chaque forme ajoute une fonction et garde toutes les précédentes. Acheter et vendre reste possible à tous les âges.

| Âge | Forme | Fonction nouvelle | Ce qui se passe | Ce que vous y gagnez |
|---|---|---|---|---|
| III | Marché | La part | Les paysans y apportent leurs récoltes, les habitants viennent s'y nourrir | Votre part : 10, 20 ou 30 %, au choix |
| IV | Grande Halle | Commandes | Un marchand demande par exemple 200 pains en 5 jours | Payé 2 fois le prix |
| V | Bourse | Contrats | Une livraison chaque jour, à prix fixe | Ce que votre terre n'a pas arrive quand même |
| VI | Grand magasin | Rayons | Les habitants achètent les produits de vos usines | Ville plus contente, arrivées + 25 % |
| VII | Palais des expositions | Exposition universelle | Une fois par âge, la ville présente ses inventions | Une recherche à moitié prix, sauf le passage d'âge |
| VIII | Centre commercial | Visiteurs | Des voyageurs et les habitants de vos autres villes viennent dépenser | De l'argent sans vendre vos ressources |
| IX | Marché numérique | Achat automatique | Le marché achète seul quand un compteur passe sous votre seuil | 0 rupture de stock tant qu'il reste de l'argent |
| X à XII | Marché colonial | Échanges entre mondes | Vos mondes s'envoient ce qu'ils ont en trop | Le surplus d'un monde nourrit l'autre |

- **La part du joueur :** 10 % (habitants contents), 20 % (ni contents ni mécontents), 30 % (habitants mécontents). Elle se règle à tout moment. Avant le marché, les paysans installés déposent tout au stock commun, comme à l'Âge II ★.
- **En nature, puis en argent :** une part des récoltes et des ventes aux Âges III à V, de l'argent à partir de l'Âge VI. Toutes les zones la versent. L'impôt (Lois et fiscalité, Âge III) s'y ajoute.
- **Les ouvrages posés à la main** (mines, fonderies, centrales) ne versent pas une part : ils donnent tout au joueur.
- **L'emplacement compte :** les maisons proches du marché sont mieux nourries et plus contentes. À partir de l'Âge IV, les boutiques de la zone commerciale étendent cet effet ★.
- **Les prix bougent :** plus vous vendez une ressource, moins elle vaut. Plus vous en achetez, plus elle est chère. Le prix revient en 5 jours ★.
- **Un contrat remplace un gisement absent.** Matières concernées : charbon (V), pétrole (VI), uranium (VII), terres rares (VIII), lithium (IX), cobalt (IX), nickel (IX). Il compte partout comme le gisement : conditions de passage, bâtiments, recherches. La matière coûte 1,5 fois son prix ★, donc un vrai gisement reste une chance.
- **Avant les contrats,** le fer et le cuivre qui manquent s'achètent au marché, dès l'Âge III.
- **Sans adversaire :** des marchands neutres passent toujours ★. Aucune fonction du marché ne demande une autre civilisation.

**La transformation rue par rue, à chaque passage d'âge à partir de l'Âge IV**
1. Elle part du monument de chaque zone, même s'il a encore son ancienne forme, et avance rue par rue jusqu'au bord.
2. Chaque rue est refaite dans les matériaux du nouvel âge, par ses habitants. Ils restent chez eux et gardent leur travail pendant ce temps.
3. Toute la ville est refaite en 4 jours ★ (8 minutes), quelle que soit sa taille.
4. Quand sa rue est refaite, l'habitant apprend le métier du nouvel âge : 2 jours, ou 1 seul avec une école publique (Âge VI) ★.

- **Le métier le plus courant :** paysan (III à V) → ouvrier (VI et VII) → technicien (VIII) → opérateur de robots (IX).
- **Les bras libérés :** à chaque âge, il faut moins de monde aux champs (partie 3). Les paysans en trop partent travailler dans la zone la plus récente, et déménagent si besoin.
- **Les récoltes ne suffisent pas :** dès l'Âge V, le marché achète à votre réserve la nourriture qui manque aux habitants, et vous en laisse autant que vous le décidez.
- **Ce que cela coûte ★ :** un peu du compteur Matériaux par rue. S'il est vide, la rue suivante attend. Le joueur peut aussi mettre la transformation en pause pour garder ses matériaux.
- **Jamais bloquant ★ :** aucun passage d'âge ne demande une ville entièrement refaite. Une rue en retard saute directement à l'aspect le plus récent.
- **L'aspect change, pas le nombre d'habitants :** loger plus de monde vient des évolutions.

**Qui le joueur dirige**
- Âges I et II : tout le monde, un par un, comme dans Age of Empires.
- Âges III à V : ceux qui ne se sont pas encore installés dans une zone.
- À partir de l'Âge VI et des bureaux : les civils sont autonomes. Le joueur dirige les six équipes de la ville, ci-dessous.
- À tous les âges : les soldats.

**Les équipes de la ville, à partir de l'Âge VI**

| Équipe | Clic droit sur | Résultat | Départ |
|---|---|---|---|
| Pompiers | Un incendie | Ils l'éteignent | Caserne de pompiers |
| Police | Un cambriolage, une rue | Elle arrête les voleurs ou patrouille | Commissariat |
| Hôpital | Un malade, un accident | L'ambulance soigne et ramène | Hôpital |
| Éboueurs | Un quartier entier | Ils y font leur tournée | Décharge |
| Militaires | Un ennemi, un lieu | Ils attaquent ou défendent | Fort moderne |
| Ouvriers des travaux publics | Un chantier, un bâtiment abîmé | Ils bâtissent ou réparent | Préfecture ★ |

★ = proposition.

- **Automatiques par défaut.** Les équipes travaillent seules. Dès que le joueur leur donne un ordre, elles lui obéissent. L'ordre fini, elles reprennent leur service.
- **Pourquoi automatiques :** dans le jeu actuel, un malaise doit être soigné en 25 secondes et un incendie atteint en 40 secondes.
- **Sélection, groupes et ordres à la suite :** comme dans Age of Empires.
- **Ce que le joueur apporte :** placer une équipe avant un problème, la regrouper dans un quartier, choisir l'urgence qui passe en premier.
- **Éboueurs :** ils reçoivent un quartier, pas des ordres un par un.
- **Ouvriers des travaux publics :** ils bâtissent ce que le joueur pose encore à la main (mines, gares, forts). Ce sont les héritiers des 8 premières personnes.

**Densité.** Basse à l'ouverture, moyenne à l'Âge VI (Logement ouvrier), haute à l'Âge VII (Béton armé). À l'Âge IX, les robots font travailler les zones la nuit (IA embarquée).

**Sur un nouveau monde, à partir de l'Âge X.** On recommence avec 8 astronautes dirigés un par un, comme les 8 personnes de l'Âge I. Les colons s'installent avec le même geste. Chacune des cinq zones s'y ouvre dès que son monument est en service.

## 5. Les bâtiments qui se transforment

Le joueur n'a pas à les reconstruire. S'il n'a pas l'ancien, il peut bâtir le nouveau directement.

- Grenier communautaire (I) → Grenier (III) → Moulin (IV)
- Parcelles agricoles primitives (I) → Champ (II)
- Ferme d'élevage primitive (I) → Enclos d'élevage (II)
- Grande tente communautaire (I) → Maison communautaire (II) → Centre administratif (III) → Bâtiment administratif (IV) → Hôtel de ville (V) → Préfecture (VI) → Centre de contrôle (VII) → Centre de gouvernement (VIII) → Centre de gestion urbaine (IX) → Centre spatial (X) → Commandement de système (XII)
- Atelier de métallurgie primitive (II) → Forge (III) → Fonderie royale (V)
- Palissade (II) → Rempart (III)
- Atelier (IV) → Manufacture royale (V) → Usine sidérurgique (VI) → Usine de moteurs (VII) → Usine de semi-conducteurs (VIII) → Usine robotisée (IX)
- Chantier naval (IV) → Grand arsenal naval (V) → Port militaire (VII)
- Arsenal (IV) → Fonderie d'artillerie (V)
- Château fort (IV) → Forteresse bastionnée (V) → Fort moderne (VI)
- Manufacture d'armes (V) → Usine de chars (VII)
- Centre de transmissions (VI) → Centre radio (VII) → Centre de recherche informatique (VIII) → Centre de données (IX)
- Poste radar (VII) → Centre radar (VIII)
- Base de lancement (VIII) → Centre de lancement (IX)
- Chantier naval orbital (X) → Chantier naval interstellaire (XII)
- Port orbital (X) → Station orbitale interstellaire (XII)
- Serre (X) → Ferme verticale (XI)
- Base lunaire (X) → Centre administratif planétaire (XI)
- Usine de composants (X) → Complexe industriel (XI) → Usine de structures (XII)

## 6. Ce qui a été corrigé le 24 décembre 2026

- **Blocages levés :** monnaie obligatoire à l'Âge III ; Âges VI, VIII et X payés avec une matière déjà produite ; centrale électrique dès l'Âge VI ; chantier en orbite obligatoire à l'Âge X.
- **Étapes sautées :** le mousquet demande la poudre, le lanceur réutilisable demande les fusées, et ainsi de suite d'un âge à l'autre.
- **Doublons retirés :** Sélection des cultures (II), Études et traductions (IV), Métallurgie (V), Diplomatie d'alliance et Ambassade (VII).
- **Conditions remises entre les mains du joueur :** la crise de l'Âge III commence quand il lance le passage, la cyberattaque de l'Âge IX est un exercice. Plus de guerre supposée aux Âges VII et VIII, et plus d'alliance à l'Âge VII.
- **Bonus ramenés à ce qu'il faut :** un paysan de l'Âge VII produit 9 fois plus qu'au début de l'Âge III, au lieu de 40. Les recherches vont au plus 3,5 fois plus vite, au lieu de 16.
- **Monuments :** ceux de la ville de départ s'arrêtent à l'Âge IX, chaque nouveau monde a les siens.
- **Carte sans gisement :** charbon, pétrole, uranium ou terres rares absents ne bloquent plus la partie, un contrat les remplace.
- **Ajoutés à l'Âge VI :** commissariat, caserne de pompiers et décharge, d'où partent trois des six équipes.

Les fiches civ-1 regroupées avec une autre :

| Âge | Fiche | Où elle est passée |
|---|---|---|
| II | SELECTION_CULTURES | Sélection des semences (Âge I), même gain |
| V | METALLURGIE | Métallurgie (Âge IV) et Fonderie royale (Âge V) |
| VI | HAUT_FOURNEAU | Usine sidérurgique, son premier aspect |
| III | QUARTIER_RESIDENTIEL | Aspect de la zone résidentielle à l'Âge III |
| VI | QUARTIER_OUVRIER | Aspect de la zone résidentielle à l'Âge VI |
| XII | COMPLEXE_RESIDENTIEL | Aspect de la zone résidentielle à l'Âge XII |

## 7. Les lignées, d'âge en âge

L'arbre s'allonge au lieu d'exploser : chaque lignée continue celle de l'âge précédent.

**Matières**
- I : Outils rudimentaires
- II : Cuivre
- III : Travail du fer
- IV : Artisanat urbain, Métallurgie
- V : Mécanismes, Production manufacturière
- VI : Sidérurgie, Machines-outils, Standardisation
- VII : Production standardisée
- VIII : Circuits intégrés, Affinage du silicium
- IX : IA industrielle, IA embarquée
- X : Extraction, Métallurgie spatiale
- XI : Industrie locale
- XII : Structures géantes

**Nourriture**
- I : Observation animale, Techniques de capture, Apprivoisement, Observation végétale, Sélection des semences, Outils agricoles primitifs, Organisation des troupeaux, Installations et prairies, Gestion de la reproduction, Entretien des cultures, Cycles agricoles, Outils agricoles perfectionnés
- II : Agriculture, Domestication animale, Techniques de stockage, Irrigation, Menuiserie
- III : Domaines autonomes, Araire
- IV : Charrue lourde, Moulins
- V : Rotation des cultures
- VI : Engrais
- VII : Tracteur
- VIII : Semences modernes
- IX : Agriculture de précision
- X : Cultures sous serre
- XI : Cultures en étages, Terraformation, Recyclage complet
- XII : Écosystèmes fermés

**Transport**
- I : Conservation alimentaire, Contenants
- II : Poterie, Animaux de trait
- III : Réseaux de production, Ingénierie civile
- IV : Collier d'épaule
- V : Construction navale, Navigation
- VI : Moteur thermique, Rails et locomotives
- VII : Logistique à grande échelle, Carburants
- VIII : Avion à réaction
- IX : Lanceur réutilisable, Positionnement par satellites, IA logistique
- X : Logistique orbitale, Assemblage en orbite, Carburant local
- XI : Propulsion avancée
- XII : Propulsion nucléaire électrique, Antimatière, Trous de ver artificiels (fiction)

**Construction**
- I : Outils de construction
- II : Brique crue
- III : Architecture en pierre, Conduites d'eau
- IV : Techniques de construction
- V : Immeubles de brique
- VI : Logement ouvrier
- VII : Béton armé
- VIII : Préfabrication
- IX : Bâtiments imprimés
- X : Habitats, Robotique
- XI : Voûtes pressurisées, Robots bâtisseurs lourds
- XII : Vaisseau de génération, Fondation autonome

**Savoir**
- I : Transmission des savoirs
- II : Marques administratives, Comptabilité
- III : Administration territoriale, Écriture, Cultes communs
- IV : Imprimerie
- V : Sciences, Administration
- VI : Enseignement public
- VII : Radio, Physique nucléaire, Transmissions
- VIII : Fusées, Satellites, Réseaux expérimentaux
- IX : Informatique en nuage, IA scientifique
- X : Exploration, Informatique spatiale
- XI : Enseignement colonial, Gouvernement planétaire
- XII : Voile propulsée par laser, Science à distance

**Combat**
- I : Armes de jet, Arc
- II : Défense villageoise, Pointes de cuivre
- III : Infanterie organisée, Machines de siège
- IV : Poudre et artillerie, Arbalète, Protections défensives
- V : Armes à feu, Artillerie, Fortification bastionnée
- VI : Fortifications et réserve, Armes à répétition, Artillerie rayée
- VII : Radar, Aviation, Blindage et chenilles, Sous-marins
- VIII : Missiles guidés, Systèmes embarqués
- IX : Drones, Commandement assisté
- X : Protection orbitale
- XI : Garde planétaire
- XII : Escorte
