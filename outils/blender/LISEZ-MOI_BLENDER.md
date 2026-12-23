# Scripts Blender : assets de CITÉ

Ces scripts fabriquent, dans Blender, des modèles 3D plus fins que ceux que le jeu dessine
aujourd'hui par code (`bench/building_kit.gd`), aux dimensions et aux conventions du jeu.
Ils produisent des fichiers glTF (`.gltf` + `.bin`, ou `.glb` sur demande), que Godot importe
directement, avec leurs textures.

Version 2 (plus réaliste) :
- textures procédurales calculées par le script, sans aucune image externe : brique, enduit,
  béton banché, parement, tuiles, ardoise, tôle nervurée, bois, herbe, terre labourée, pavés,
  gravillons, piste, feuillage, métal brossé, toile de store. Chaque matériau texturé a une image
  de couleur et une carte de normales (relief fin), raccordables ;
- façades en épaisseur : fenêtres en retrait entre trumeaux et allèges, menuiseries blanches à
  meneau, appuis en pierre, soubassement, corniche, bandeaux d'étage, volets sur l'ancien ;
- toits à deux pans épais avec débord, pignons dans la matière du mur, faîtière, gouttières et
  descentes ; toits-terrasses avec couvertines, climatiseurs, ventilations ;
- murs-rideaux à reflets variés, balcons à garde-corps vitré ou à barreaux, portes à encadrement,
  vitrines avec porte, store rayé et lambrequin ;
- voitures à carrosserie lissée (capot, pare-brise incliné, vitres, montants, hayon ou malle),
  pneus profilés, jantes à cinq branches, passages de roue, pare-chocs, optiques, plaques,
  rétroviseurs ; rampes de gyrophares, cabines de camion avec calandre ;
- passants en marche, silhouettes lissées (jambes, buste, bras, mains, tête, nez, oreilles,
  cheveux), sac à main, sac à dos, canne ;
- arbres à tronc effilé, charpentières et houppier en touffes de deux verts ; conifères en étages ;
- ombrage lissé par angle : les formes courbes sont lisses, les arêtes vives restent nettes.

Version 3 (encore plus fin) :
- matière : chaque matériau texturé a trois images, couleur, normales et une image « ORM »
  (occlusion des creux, rugosité, métal) ; la rugosité varie sur la surface (joints mats, tuiles
  plus lisses, métal brossé) ; usure calculée : coulures sous les appuis, salissure en pied de
  mur, mousse sur les tuiles et ardoises, rouille sur la tôle ; nouveaux motifs pierre de taille,
  zinc à joints debout, panneaux solaires, terre cuite ;
- variété : enduits, briques, pierre, bardages et toitures reçoivent une teinte propre à chaque
  bâtiment (couleur de sommet `COLOR_0`, multipliée par la texture), si bien qu'une rue n'est plus
  faite de clones ; le LOD1 garde la teinte de son LOD0 ;
- intérieurs : les vitres des fenêtres montrent une pièce (mur, parquet, plafonnier, meubles,
  rideaux, stores ou voilages, reflet du ciel), tirée au hasard dans un atlas de 16 pièces
  (`tex_interieurs.png`, 1024 px) ;
- éléments rapportés : soupiraux à grille, climatiseurs muraux, paraboles, boîte aux lettres et
  digicode à la porte, lettres en relief des enseignes, descentes d'eau, antennes ;
- toits : lucarnes sur les maisons, souches de cheminée à mitrons, panneaux solaires sur un pan,
  comble à la Mansart en zinc avec lucarnes en pierre ;
- styles : les immeubles résidentiels « Récent » sont tirés entre trois styles, moderne (enduit,
  balcons), haussmannien (pierre de taille, commerces en rez-de-chaussée, balcons filants en fer
  forgé aux 2ᵉ et dernier étages, comble mansardé) et brique (bandeaux, volets).

Ils ne modifient pas le jeu : brancher ces modèles dans le jeu est une étape à part.

## Ce qui est produit

| Famille | Contenu | Fichiers |
|---|---|---|
| `zones` | Résidentiel, commerce, bureaux, industrie, agriculture ; 3 générations (Ancien, Récent, Nouvelle génération) ; lots 1×1, 2×1, 2×2, 2×3 (agriculture : 1×1, 2×1, 2×2) ; 2 variantes | `batiments/res`, `com`, `off`, `ind`, `agri` |
| `services` | Les 21 types de `SVC` (centrale, château d'eau, clinique, école, commissariat, caserne, parcs, place, horloge, stade, dépôt de bus, foyer, soupe populaire, parking, décharge, incinérateur, épuration, bibliothèque, salle des fêtes, maison des associations), chacun à son emprise | `services/` |
| `vehicules` | Citadine, berline, SUV, taxi, scooter, vélo, bus, camion de livraison, camion-benne, pompiers, ambulance, police | `vehicules/` |
| `pietons` | Homme, femme, enfant, personne âgée (avec canne) | `pietons/` |
| `mobilier` | Arbre, grand arbre, conifère, buisson, lampadaire, banc, poubelle, abribus, feu tricolore | `mobilier/` |

Chaque modèle existe en deux niveaux de détail : `nom.gltf` (LOD0, de près) et `nom_lod1.gltf`
(LOD1, de loin : mêmes volumes, fenêtres peintes en bandes, moins de facettes), chacun avec son
`.bin`. Les textures sont dans `textures/` (85 PNG : 28 matériaux × couleur, normales, ORM, de
512 × 512, plus l'atlas des intérieurs ; partagés par tous les modèles) :
les `.gltf` y renvoient par chemin relatif, il faut donc copier ce dossier avec les modèles en
gardant la même arborescence.
`catalogue.json` liste tous les modèles avec leur type dans le jeu, leur emprise, leurs
dimensions, leur nombre de triangles et leurs matériaux.

Ordres de grandeur en triangles :

| Famille | LOD0 | LOD1 |
|---|---|---|
| Véhicules | 680 à 3 900 | 260 à 610 |
| Passants | 1 180 à 1 330 | 440 à 560 |
| Mobilier | 150 à 630 | 30 à 260 |
| Services | 180 à 5 600 | 25 à 430 |
| Bâtiments de zone | 120 à 18 800 (grandes tours) | 20 à 710 |

Le LOD0 a gagné en détail (2 à 4 fois plus de triangles qu'en version 1) ; le LOD1 reste léger.
Pour 2 000 passants à l'écran, le LOD1 doit servir au-delà de quelques dizaines de mètres.

## Conventions

- Unités en mètres ; une case = 12 m ; un étage = 3 m ; une travée de fenêtres = 3 m (comme le
  shader de façade du jeu).
- Origine au centre de l'emprise, au sol. Recul de 1,5 m par rapport au bord du lot (trottoir).
- Façade sur rue et avant des véhicules vers +Z dans Godot (−Y dans Blender).
- Matériaux à noms fixes (`vitre`, `facade`, `toit`, `peinture`, `haut`, `bas`…) : le jeu peut
  les remplacer à l'import par ses propres matériaux (vitres éclairées la nuit, teinte par
  instance). `peinture` (véhicules) et `haut`/`bas` (passants) sont unis, ce sont les parties que
  le jeu colore pour chaque instance. Les matériaux de construction et de végétation sont
  texturés (tableau `TEXTURES` de `commun.py` : motif et taille d'un pavé de texture en mètres).
- Coordonnées de texture en mètres, calculées face par face : les briques et les tuiles restent à
  la bonne échelle quelle que soit la taille du bâtiment.
- Faces arrière non dessinées (`doubleSided` faux) : moins de travail pour la carte graphique.

## Lancer les scripts

Il faut Blender 4.2 ou plus récent (testé avec Blender 5.3).

**En ligne de commande (recommandé)**, depuis le dossier du projet :

```
"C:\Program Files\Blender Foundation\Blender 4.2\blender.exe" -b -P outils\blender\generer_tout.py -- --sortie assets_blender
```

Options, après `--` :
- `--sortie DOSSIER` : dossier des fichiers produits (par défaut `assets_blender` à la racine du
  projet) ;
- `--familles zones,services,vehicules,pietons,mobilier` : seulement certaines familles ;
- `--variantes N` : nombre de variantes par zone, génération et forme de lot (2 par défaut) ;
- `--sans-lod1` : seulement les LOD0 ;
- `--apercu` : une image PNG par famille dans `apercus/` (rendu Cycles sur le processeur, une à
  quelques minutes par image) ;
- `--format glb` : un seul fichier `.glb` par modèle, textures incluses (plus simple à manipuler,
  mais chaque fichier embarque ses images : beaucoup plus lourd) ;
- `--sans-textures` : matériaux unis, comme la version 1 ;
- `--textures-externes DOSSIER` et `--sans-usure` : voir « Textures externes » ;
- `--textures-hd` : images de 1024 × 1024 au lieu de 512 (plus net de près, environ 3 fois plus
  lourd : 70 Mo de textures au lieu de 26).

La génération complète (160 modèles, 640 fichiers et 85 textures, environ 80 Mo) prend une
vingtaine de secondes. Le dossier de sortie
reçoit un fichier `.gdignore` : Godot ne l'importe pas tant que les modèles ne sont pas branchés
dans le jeu (supprimer ce fichier ce jour-là).

**Depuis l'interface de Blender** : onglet *Scripting*, *Open*, choisir
`outils/blender/generer_tout.py`, puis *Run Script*. Le script travaille dans une nouvelle scène
« CITE_assets » et ne touche pas à vos scènes ; les fichiers vont dans `assets_blender` à la
racine du projet.

## Modifier un modèle

Chaque modèle est une fonction Python courte :
- `batiments_zones.py` : `residentiel`, `commerce`, `bureaux`, `industrie`, `agriculture` ;
  chacune traite les trois générations ;
- `batiments_services.py` : une fonction par service ; le tableau `SERVICES` donne le type du
  jeu et l'emprise ;
- `vehicules.py`, `pietons_mobilier.py` : une fonction par modèle.

Les pièces de base sont dans `commun.py` : `boite`, `cylindre`, `sphere`, `boule` (icosphère
bosselée), `barre`, `prisme_x` et `prisme_y` (profil extrudé), `loft` (surface passant par des
sections), `revolution` (tour), `face`, `plan`, et les pièces d'architecture (`fenetres`,
`cadre`, `balcons`, `vitrine`, `porte`, `toit_plat`, `toit_deux_pans`, `acrotere`, `arbre`,
`cloture`). `fenetres(..., mat_mur=...)` donne la façade en épaisseur ; sans `mat_mur`, chaque
fenêtre reçoit un encadrement saillant.
Les couleurs des matériaux sont dans le tableau `MATERIAUX` de `commun.py`, les motifs de
texture dans `textures.py` (numpy, inclus dans Blender).

Règle à respecter en ajoutant des pièces : deux faces ne doivent jamais se superposer dans le
même plan (scintillement dans le jeu, taches noires au rendu). Décaler l'une d'un centimètre.

Pour voir un modèle dans Blender sans tout exporter, dans la console Python de Blender :

```python
import sys; sys.path.insert(0, r"C:\...\outils\blender")
import commun, vehicules
import textures; textures.dossier_textures(r"C:\...\assets_blender\textures")
m = commun.Maillage("essai"); vehicules.pompiers(m, True); m.objet(bpy.context.scene.collection)
```

## Textures externes (photos téléchargées)

Les textures calculées peuvent être remplacées, matériau par matériau, par des photos de
matériaux libres de droits (CC0) : Poly Haven, ShareTextures, cgbookcase… Prendre du 1K ou du 2K
(le script les ramène de toute façon à 512 px, ou 1024 px avec `--textures-hd`).

1. Créer un dossier `textures_externes` à la racine du projet (à côté d'`assets_blender`) : il est
   pris automatiquement, y compris depuis l'interface de Blender. Ailleurs, le donner avec
   `--textures-externes C:\chemin\textures_externes`.
2. Y mettre un sous-dossier par matériau, avec les fichiers tels que téléchargés, sans les
   renommer :

| Sous-dossier | Matériaux du jeu servis | Taille par défaut |
|---|---|---|
| `brique` | façades en brique | 1,5 m |
| `enduit` (ou `platre`) | façades enduites, claires et ordinaires | 4 m |
| `pierre_taille` (ou `pierre`) | pierre de taille | 4 m |
| `tuiles` | tuiles et terre cuite | 4 m |
| `ardoise` | ardoise | 2 m |
| `beton` | béton, béton sombre | 3 m |
| `bitume`, `asphalte` ou `gravier` | toits-terrasses | 3 m |
| `paves` | sol | 1,2 m |
| `bois` | bois, volets | 2 m |
| `bardage` ou `tole` | bardages, bardage rouge | 5 m |
| `zinc`, `metal`, `herbe`, `terre`, `ecorce`, `feuillage`, `panneaux` | du même nom | 3 m |

   **Les dossiers tels que téléchargés sont reconnus à leur nom**, sans les renommer : un paquet
   Poly Haven « .blend » extrait (`red_brick_4k.blend`, `roof_tiles_4k.blend`,
   `plastered_wall_02_4k.blend`…) est servi comme `brique`, `tuiles`, `enduit`… ; les images sont
   cherchées dans tous ses sous-dossiers (`textures/`), le fichier `.blend` est ignoré. Mots
   reconnus : brick, plaster, roof_tile, roof_slate, stone_wall, stone_tile_wall, asphalt, gravel,
   cobble, concrete, plank, wood, corrugated, zinc, grass, bark, dirt, soil, metal… Une texture
   de sol en ardoise (`slate_floor`) est écartée : ce n'est pas une ardoise de toit.
   Un nom de matériau de `commun.py` (`facade_brique`, `toit`…) est aussi accepté. Deux
   sous-dossiers qui visent le même matériau (`asphalte` et `gravier`, par exemple) : seul le
   premier par ordre alphabétique sert, le compte rendu le signale.
3. Fichiers reconnus à leur nom : couleur (`diff`, `albedo`, `color`, `basecolor`), normales
   (`nor_gl`, `normal` ; une carte `nor_dx` est retournée automatiquement, la GL est préférée),
   rugosité (`rough`), occlusion (`ao`), métal (`metal`), relief (`disp`, `height`). Formats
   PNG, JPG, WebP, TGA, TIFF, EXR (un JPG ou PNG est préféré à un EXR pour la même carte). **Seule la couleur est obligatoire** : sans normales, elles sont
   tirées du relief (`disp`) ou, à défaut, de la couleur ; de même pour l'occlusion et la
   rugosité.
4. Taille réelle : un fichier `taille.txt` dans le sous-dossier, contenant le côté de la photo
   en mètres (par exemple `2.5`), remplace la valeur par défaut. Poly Haven l'indique sur la page
   de chaque texture. Si les briques paraissent trop grosses ou trop petites, c'est ce nombre
   qu'il faut changer.
5. Le premier matériau de la liste garde les couleurs de la photo ; les suivants (façade claire,
   béton sombre, bardage rouge…) sont recolorés. La teinte propre à chaque bâtiment s'applique
   toujours par-dessus. L'usure calculée (coulures, salissure, mousse, rouille) aussi, sauf avec
   `--sans-usure`.

Le script écrit `textures_externes.txt` dans le dossier de sortie : matériaux trouvés, fichiers
reconnus, ce qui a été calculé, et sous-dossiers ignorés (nom inconnu, pas d'image de couleur).
Tailles par défaut réglées sur les textures Poly Haven red_brick, roof_tiles, stone_tile_wall,
asphalt_02, plastered_wall_02, concrete, cobblestone_floor_03, wood_planks et corrugated_iron_03. Il pose aussi un fichier `.gdignore` dans `textures_externes`, pour que Godot n'importe pas ces
photos. Une photo se répète tous les « taille » mètres : sur un grand mur, un motif marqué (une
brique plus sombre) peut se voir revenir.

## Import dans Godot

Godot importe les `.gltf` avec leurs trois images par matériau (couleur, normales, rugosité et
occlusion lues dans l'image ORM). L'importeur oublie parfois d'activer « couleur de sommet comme
albédo » sur la première surface d'un modèle, qui perd alors sa teinte propre : choisir
`outils/blender/import_cite.gd` comme *Script d'import* (dock Import, onglet Scène) corrige cela
sur toutes les surfaces.

## Pour les brancher dans le jeu (étape suivante, non faite)

Le jeu dessine des dizaines de milliers d'objets par instanciation (`MultiMesh`). Pour utiliser
ces modèles, il faudra : charger le maillage du `.gltf` à la place de celui de `building_kit.gd`
pour chaque type, remplacer les matériaux par ceux du jeu (vitres, teinte par instance),
choisir la distance de passage LOD0 → LOD1, puis mesurer le coût sur le PC (choix P du menu de
tests). C'est une intervention à décider.
