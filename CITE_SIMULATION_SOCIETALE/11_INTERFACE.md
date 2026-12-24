# 11 — Interface et écran d'accueil

Demande du propriétaire, 23 décembre 2026 : interface qui s'adapte à l'écran et à la taille d'interface choisie, paramètres en onglets, écran d'accueil vivant (de la Lune à la Terre, puis un quartier bâti pour lui), nouvelle partie en deux étapes. Branche `interface`, posée sur `zoom-joueur` 1ca27d5, point de restauration `avant-interface`. Style « Orbite » (§6) : branche `orbite`, posée sur `interface` fdf91b1, point de restauration `avant-orbite`. Écran de jeu « Cadran » (§7) et Gestion « Cockpit » (§8) : branche `cadran-cockpit`, posée sur `orbite` aabea6b, point de restauration `avant-cadran-cockpit`. **À valider.** Les valeurs marquées [PI] sont des choix d'interface à régler à l'usage.

## 1. Adaptation à l'écran

`bench/ui/echelle.gd` calcule une seule échelle pour tout le jeu : la taille de la fenêtre donne l'échelle de base (dessin d'origine 2340 × 1080), multipliée par le réglage « Taille de l'interface » (0,85 ; 1 ; 1,2 ; 1,4). Deux garde-fous : un texte ne descend jamais sous 55 % de sa taille d'origine [PI], et la place offerte ne descend jamais sous 1200 × 760 unités [PI]. Sur un petit écran, « Grande » et « Très grande » peuvent donc donner le même résultat.

Le reste se range seul quand la place change :

| Élément | Ce qui change |
|---|---|
| Fenêtres (`bench/ui/fenetre.gd`) | Largeur et hauteur bornées à l'écran ; contenu qui défile ; cartes l'une sous l'autre si c'est étroit |
| Paramètres | Onglets à gauche, ou au-dessus de la page si c'est étroit |
| Barre du haut de la ville | Nom et date raccourcis avant de sortir de l'écran |
| Outils | Les 11 outils toujours visibles sur le bord de la planète (§7) ; les autres panneaux se placent au-dessus |
| Options d'un outil | Sur une orbite, ou sur deux si elles n'y tiennent pas |
| Fiches, conseils, missions, journal, pause | Hauteur bornée, contenu qui défile. La fiche d'un bâtiment et les options d'un outil ne s'affichent jamais ensemble |
| Gestion | Le nombre de colonnes suit la largeur, les blocs se rangent sans trou ; fenêtres bornées à l'écran, contenu qui défile |

Un outil pas encore débloqué est grisé ; le palier demandé est dans son infobulle (avant : une deuxième ligne sous le nom, qui faisait dépasser la barre de l'écran).

## 2. Écran d'accueil

Scène de départ : `bench/accueil/accueil.tscn`. Sept boutons dans Age Of Serenity : Continuer, Âge I : le camp (`docs/AGE_OF_SERENITY.md`, parties 8 et 9), Nouvelle partie, Charger une partie, Paramètres, Crédits, Quitter. Chaque fenêtre se ferme avec Échap.

- **Continuer** reprend la partie enregistrée en dernier, à l'endroit quitté : une ville, un lieu d'une planète ou la vue d'ensemble. Grisé s'il n'y a aucune partie.
- **Nouvelle partie** : 1) Système solaire ou Système aléatoire (Annuler, Suivant) ; 2) Facile, Normale ou Difficile (Précédent, Suivant). Une planète, sa lune et la lumière de la fenêtre changent avec la difficulté : planète presque pleine et lumière d'aube, croissant bleu, éclipse totale à l'anneau rouge. « Suivant » ouvre la vue d'ensemble.
- **Charger une partie** : parties sur des planètes, puis villes hors planète des anciennes versions. Supprimer demande une confirmation ; les villes d'avant cette version ne peuvent pas être supprimées ici.
- **Crédits** : équipe, moteur, extensions, images et données, avec les mentions que les licences demandent.

La difficulté fixe l'argent de départ de **chaque ville fondée** : 100 000 €, 50 000 € ou 25 000 €, comme avant. Rien d'autre ne change pour l'instant.

## 3. Parties

`bench/parties.gd`. Une partie = un dossier `user://parties/<numéro>/` : une fiche (`partie.json` : système, graine, difficulté, dernier endroit) et ses villes. Deux parties sur le même système ne se mélangent plus. Les villes déjà fondées dans `user://planetes/` restent où elles sont et apparaissent dans la liste, regroupées par système. Les emplacements 1 à 3 et la sauvegarde automatique restent lisibles.

Le type de carte et la case « tutoriel » ne sont plus demandés à la nouvelle partie : la carte vient de la planète, le tutoriel est dans le menu pause. Le nom de la ville se choisit en la fondant.

## 4. Décor cinématique

`bench/accueil/decor.gd` enchaîne, sans chargement visible : lever de Terre au-dessus de la Lune (9 s), trajet vers la Terre (11 s), descente jusqu'au quartier, arrivée (13 s), puis cinq plans qui tournent en boucle avec un fondu. Durées [PI]. Tout se passe dans le vrai jeu : ce sont la planète et la ville du jeu, sans interface et sans sauvegarde (`vitrine`).

- Le quartier est une vraie ville de 759 bâtiments au bord de la mer, en Corse. Il est bâti par `outils/gen_quartier_accueil.gd` et livré dans `bench/accueil/quartier/`. Le jeu refuse d'y écrire.
- Le menu répond dès l'ouverture : le décor se charge derrière.
- « Animations : Réduites » remplace le voyage par une image calme de la Lune et de la Terre.
- Le décor est supprimé dès qu'une partie s'ouvre.

## 5. Paramètres

Six onglets : Affichage, Graphismes, Interface, Jeu, Réalisme, Son. La même fenêtre sert à l'accueil, dans la ville et sur la planète. Un choix s'applique et s'enregistre tout de suite. Les anciens réglages du joueur sont gardés. « Mesures à l'écran » commande maintenant aussi le compteur d'images par seconde.

## 6. Style « Orbite »

Choix du propriétaire, 23 décembre 2026 (« Je choisi orbite »), parmi les trois styles d'une maquette animée. Une seule charte pour l'accueil, la planète et la ville : `bench/ui/kit.gd`. Les constantes `UI_*` de `city_data.gd` en viennent.

- **Couleurs** : panneaux bleu nuit presque noirs, lumière d'atmosphère bleu pâle pour les traits et ce qui est choisi, ivoire pour l'action principale. Le vert, le jaune et le rouge restent réservés aux états.
- **Polices** : Unbounded pour les titres, Figtree pour le reste (`bench/ui/polices/`, licence SIL OFL 1.1, textes de licence à côté, citées dans les crédits).

Chaque action a son mouvement ; aucun ne sert à deux choses. Durées [PI].

| Action | Mouvement | Durée | Fichier |
|---|---|---|---|
| Ouvrir une fenêtre | **Lever** : un cercle de lumière part du point touché et découvre la fenêtre | 0,68 s | `bench/ui/orbite.gd` |
| Fermer une fenêtre | **Éclipse** : une ombre ronde passe devant, il reste un croissant | 0,56 s | `bench/ui/orbite.gd` |
| Suivant | **Orbite avant** : le contenu tourne autour d'un centre lointain, la suite vient du fond | 0,76 s | `bench/ui/orbite.gd` |
| Précédent | **Orbite arrière** : la même rotation à l'envers, l'étape précédente vient de devant | 0,64 s | `bench/ui/orbite.gd` |
| Changer d'onglet | **Horizon** : les lignes montent, ou descendent si l'onglet est au-dessus | 0,56 s | `bench/ui/orbite.gd` |
| Changer de sélection | **Satellite** : un petit astre vole d'une option à l'autre avec une traînée | selon la distance | `bench/ui/satellite.gd` |
| Changer un réglage | **Roulis** : le curseur ivoire roule jusqu'au choix | 0,44 s | `bench/ui/roulis.gd` |
| Survoler un bouton | Une lumière suit la souris sous le texte | continu | `bench/ui/effets_boutons.gd` |
| Choisir au clavier | Une comète fait le tour du bouton | 1,7 s par tour | `bench/ui/effets_boutons.gd` |
| Cliquer | Le bouton s'enfonce, une onde part du point touché | 0,73 s | `bench/ui/effets_boutons.gd` |
| Lancer la partie | **Départ** : les étoiles s'étirent | 0,95 s | `bench/ui/orbite.gd` |

Règles tenues par le code :

- Aucun mouvement ne fait attendre. Une fenêtre fermée l'est tout de suite ; l'éclipse se joue sur une copie qui ne prend ni la souris ni le clavier. Une fenêtre rouverte pendant l'éclipse est entière.
- La pause de la ville et de la planète utilise Lever et Éclipse. La partie repart dès le clic, avant la fin de l'éclipse. Les panneaux de travail (outils, fiches, Gestion) gardent leurs apparitions courtes : ils s'ouvrent sans arrêt.
- Le masque d'une fenêtre et les effets d'un bouton n'existent que pendant leur mouvement ; au repos, rien n'est calculé. Exception : la planète de l'écran Difficulté, tant qu'il est ouvert.
- « Animations : Réduites » supprime tous ces mouvements ; l'état choisi reste visible (contour, fond, satellite posé).
- Clavier : flèches pour choisir, Entrée pour avancer, Échap pour fermer. Une demande grave (supprimer) s'ouvre sur « Annuler », avec une lumière rouge.

## 7. Écran de jeu « Cadran »

Choix du propriétaire, 23 décembre 2026 (« Je choisi Cadran et cockpit »). Fichiers : `bench/ui/cadran.gd` (dessin et placement), `bench/ui/fiche.gd` (fiche d'un bâtiment). `game_scene.gd` garde les boutons et leurs actions.

- Une planète se lève en bas de l'écran. Les 11 outils suivent son bord ; la date, la météo et les vitesses sont au centre. La lumière du bord suit l'heure : à gauche le matin, en haut à midi, à droite le soir.
- Les options de l'outil choisi se placent sur une orbite au-dessus de lui.
- À gauche : annuler, vues, météo, promenade. À droite : missions, conseils, journal. Un seul panneau ouvert par côté.
- La fiche d'un bâtiment s'ouvre à côté de lui, reliée par un trait. « Régler » mène à l'outil qui résout chacun de ses problèmes.

| Action | Mouvement |
|---|---|
| Choisir un outil | Le satellite suit le bord et s'arrête devant lui, avec un rebond |
| Ouvrir ses options | Elles partent de l'outil et rejoignent leur place, les plus proches d'abord |
| Passer à un autre outil | L'orbite des options tourne dans le sens du déplacement |
| Fermer | L'orbite s'enfonce derrière la planète |
| Ouvrir un panneau de côté | Il se redresse autour de son coin |

## 8. Gestion « Cockpit »

Fichiers : `bench/gestion/` et `bench/gestion.gd` (ouverture, fermeture, dossiers détaillés). Aucune règle de la simulation n'est changée : Gestion lit, et les réglages passent par les mêmes fonctions qu'avant.

**Le tableau.** Des blocs que le joueur choisit. Trois tableaux prêts : Essentiel, Argent, Habitants. « Organiser » permet de glisser un bloc, de changer sa taille, de le retirer ou d'en ajouter un parmi 23 ; le résultat devient « Le mien » et les tableaux prêts restent intacts. Des flèches font la même chose sans glisser. La disposition est gardée d'une partie à l'autre, dans un fichier de réglages à part.

**Trouver une information.**

- Un clic sur un titre agrandit le bloc : la réponse en une phrase à une question simple (« Y a-t-il du travail pour tous ? »), puis tous les chiffres du sujet. Un clic sur un chiffre dit ce qu'il mesure, son objectif et ses causes.
- « À régler en premier » classe les problèmes. Chacun donne sa raison, l'effet attendu et un bouton qui ferme Gestion avec le bon outil en main.
- « Chercher » (touche / ou Ctrl+F) trouve un chiffre, un problème, un quartier, un bâtiment à construire ou une commande, avec ou sans accents.
- La carte en relief montre un sujet à la fois ; « Voir dans la ville » ouvre la même vue dans la ville.
- Toutes les courbes montrent le même jour sous la souris. Un losange marque chaque mise en service.

**Impôts et budgets.** Les réglages sont d'abord un essai : l'effet direct sur le solde du mois est affiché, rien ne change dans la ville avant « Appliquer ». Cet effet ne compte pas les conséquences indirectes (départs, moral).

**Épingles.** Trois blocs au plus restent sur l'écran de jeu, à droite. Ils s'effacent quand un panneau, une fiche ou le tutoriel a besoin de la place, et sur une fenêtre étroite.

**Les dossiers.** Les six anciennes pages (Économie et emploi, Logement et social, Mobilité, Cadre de vie, Budget et politique, Bâtiments) sont gardées ; on y arrive par la recherche ou par « Dossier complet ».

**L'argent réel.** L'ancien écran donnait le solde prévu au budget, sans les vols, les sinistres ni les travaux. « Où va l'argent » suit l'argent réellement encaissé et dépensé sur les 7 derniers jours, ramené au mois. Les emprunts sont comptés à part.

| Action | Mouvement | Durée [PI] |
|---|---|---|
| Ouvrir Gestion | Lever, puis les blocs se posent un à un | 0,55 s par bloc |
| Changer l'ordre ou une taille | Les blocs glissent vers leur nouvelle place | 0,5 s |
| Agrandir un bloc | La fenêtre grandit depuis la place du bloc | 0,5 s |
| Épingler | L'épingle tombe et se plante, avec un rebond | 0,74 s |
| Changer de sujet sur la carte | Les couleurs changent en onde | — |
| Un chiffre change | Le nombre roule, la barre s'étire, la ligne glisse à son nouveau rang | — |
| Aller agir sur la ville | **Plongée** : le tableau grandit et s'efface | 0,36 s |

**Coût.** La ville couverte par Gestion n'est plus dessinée après une seconde. Pendant que la ville tourne, les blocs se mettent à jour par petites parts de 5 ms par image. Le relevé du jour est réparti en quatre étapes de l'horloge (« gestion 1/4 » à « gestion 4/4 »).

**Sauvegardes.** Une valeur par jour et par chiffre, 360 jours au plus, compressée dans la clé `gestion.suivi`. Une sauvegarde d'avant se charge et le suivi commence au jour du chargement. Un suivi abîmé est ignoré sans perdre le reste.

## 9. Tests

`test_interface` : fenêtres de l'accueil, panneaux de la ville, Gestion et planète, à neuf tailles d'écran au plus et quatre tailles d'interface ; rien ne sort de l'écran, les panneaux ne se recouvrent pas, y compris avec les animations. Peut se lancer par parties : `accueil`, `ville`, `gestion`, `planete`. `test_accueil` : le parcours complet d'une partie, puis le décor. `test_orbite` : chaque mouvement, son sens, ses interruptions (rouvrir pendant la fermeture, cliquer deux fois), le clavier, les animations réduites et la pause en ville ; parties `accueil`, `ville`, et `vues` pour enregistrer les images. Choix **I** du menu des tests.

`test_cadran` : outils, options, coins, panneaux et fiche, par de vrais clics. `test_cockpit` : blocs, fenêtres, recherche, solutions, réglages, épingles, sauvegardes et mouvements, par de vrais clics ; les chiffres affichés sont comparés à ceux du jeu. Se lance aussi par parties : `chiffres`, `organiser`, `recherche`, `solutions`, `reglages`, `dossiers`, `epingles`, `sauvegarde`, `mouvements`. Ces deux tests ne sont pas encore dans le menu Windows.

## 10. Limites connues

- Rendu vérifié seulement avec un rendu logiciel, sans carte graphique : la fluidité du décor et des mouvements, et la mémoire vidéo, restent à mesurer sur le PC.
- Le son n'existe pas encore ; ses réglages sont enregistrés d'avance.
- Noms de l'équipe à compléter dans `bench/ui/credits.gd`.
- Gestion : les dossiers « Budget et politique » et « Logement et social » demandent plus d'une image pour se remettre à jour (T-PERF-08) ; ils ne le font que toutes les 2 secondes, ouverts.
- Après le chargement d'une partie, quelques chiffres des anciens dossiers (entreprises, trajets d'hier) restent vides jusqu'au jour suivant, comme avant ; le tableau montre à la place le dernier jour connu.
