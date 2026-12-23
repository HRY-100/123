# I-00-02 — Mesures sur ton PC : instructions pas à pas

Durée totale : environ 45 minutes, dont 30 où le PC travaille seul.
Ces mesures ne modifient rien dans le jeu ni dans tes sauvegardes.

## 0. Préparer

1. Ouvre le paquet `CITE-I-00-02-outils-mesure.zip`. Il contient deux fichiers : `ville_ref.gd` et `mesure_pc.gd`.
2. Copie-les dans le dossier `outils\tests\` de ton projet CITÉ (celui qui contient `project.godot`).
3. Branche le chargeur. Ferme les autres programmes (navigateur, jeux, logiciels de discussion).
4. Ouvre PowerShell dans le dossier du projet : dans l'Explorateur, ouvre le dossier du projet, clique dans la barre d'adresse, tape `powershell` puis Entrée.
5. Dans les commandes ci-dessous, remplace `godot.exe` par le chemin de ta version console de Godot, entre guillemets si le chemin contient des espaces. Par exemple : `& "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"`.

## 0 bis. Régler le PC (une seule fois, avant les mesures)

1. Copie `config_pc.ps1` dans le dossier `outils\` du projet, puis lance (en remplaçant le chemin par celui de ton Godot) :
   `powershell -ExecutionPolicy Bypass -File outils\config_pc.ps1 -Godot "C:\chemin\Godot_v4.7.2-stable_win64_console.exe"`
   Pour revenir en arrière : `powershell -ExecutionPolicy Bypass -File outils\config_pc.ps1 -Annuler`.
2. Panneau de configuration NVIDIA > Gérer les paramètres 3D > Paramètres de programme > Ajouter : la version console de Godot, la version normale, puis `export\CITE.exe`. Pour chacun :
   - Processeur graphique préféré : processeur NVIDIA hautes performances ;
   - Mode de gestion de l'alimentation : performances maximales de préférence ;
   - Optimisation threadée : activé ;
   - Synchronisation verticale : utiliser le paramètre de l'application 3D ;
   - Lissage (mode) : contrôlé par l'application ; FXAA : désactivé ;
   - Fréquence maximale d'images : désactivé ;
   - Filtrage de texture – qualité : hautes performances ;
   - Taille du cache des ombrages (onglet « Paramètres globaux ») : illimité.
3. Pilote : si `config_pc.ps1` affiche un pilote NVIDIA de 2021 ou plus ancien, installe le dernier pilote proposé par NVIDIA pour « GeForce GTX 1050 Ti (Notebooks) », puis redémarre.
4. Ne change pas les paramètres graphiques du jeu avant les mesures : elles doivent se faire avec les réglages actuels.

## 0 ter. Suivre la carte graphique pendant les mesures

Ouvre une deuxième fenêtre PowerShell et laisse-y tourner cette commande pendant toutes les mesures (Ctrl + C pour l'arrêter à la fin) :

```
nvidia-smi --query-gpu=timestamp,temperature.gpu,clocks.gr,power.draw,pstate,clocks_throttle_reasons.active --format=csv -l 1 > gpu.csv
```

Elle note chaque seconde la température, la fréquence et l'état de la carte : cela montre si elle ralentit en chauffant. Si la commande est introuvable, essaie `C:\Windows\System32\nvidia-smi.exe` à la place de `nvidia-smi`. Le PC doit rester branché sur le secteur.

## 1. Vérifier la carte graphique

Lance une première commande (elle crée aussi la ville la plus légère) :

```
godot.exe --path . -s res://outils/tests/mesure_pc.gd -- --profil 1000 --duree 180 --qualite 0 *> mesure_1000.txt
```

Une fenêtre s'ouvre ; ne la touche pas et ne la mets pas en arrière-plan. Elle se ferme seule après 4 à 5 minutes.
Ouvre ensuite `mesure_1000.txt` avec le Bloc-notes. Tout en haut, il doit y avoir « NVIDIA GeForce GTX 1050 Ti ». Si c'est « Intel », règle Godot sur « Hautes performances » (Paramètres Windows > Affichage > Graphiques) et relance la commande.

## 2. Les deux autres tailles de ville

Même chose, l'une après l'autre (environ 5 minutes chacune) :

```
godot.exe --path . -s res://outils/tests/mesure_pc.gd -- --profil 10000 --duree 180 --qualite 0 *> mesure_10000.txt
godot.exe --path . -s res://outils/tests/mesure_pc.gd -- --profil 25000 --duree 180 --qualite 0 *> mesure_25000.txt
godot.exe --path . -s res://outils/tests/mesure_pc.gd -- --profil 25000 --duree 180 --qualite 6 *> mesure_25000_q6.txt
```

## 3. Le coût des calculs de la ville

```
godot.exe --path . -s res://outils/tests/test_audit.gd *> audit.txt
```

Environ 1 minute.

## 4. Les captures d'écran de l'interface

```
godot.exe --path . -s res://outils/tests/test_ui.gd *> ui.txt
godot.exe --path . -s res://outils/tests/test_ui_rapide.gd *> ui_rapide.txt
```

Ne touche ni à la souris ni au clavier pendant ces tests. Les images vont dans le dossier `%APPDATA%\Godot\app_userdata\CITE\gtest` (colle ce chemin dans la barre d'adresse de l'Explorateur).

## 5. Fenêtre réduite (dans le jeu exporté)

1. Lance `export\CITE.exe` (s'il n'existe pas : Projet > Exporter > « Windows Desktop » > Exporter le projet).
2. Charge une partie ou commence-en une, et passe en vitesse × 8 (touche F4).
3. Ouvre le Gestionnaire des tâches (Ctrl + Maj + Échap), onglet Processus. Note le pourcentage de processeur de CITÉ après 1 minute au premier plan.
4. Réduis la fenêtre du jeu. Attends 10 minutes, puis note le pourcentage de processeur de CITÉ.
5. Note aussi la « Limite d'images » choisie dans les paramètres du jeu (30, 60, 120 ou aucune).

## 6. Ce qu'il faut me renvoyer

- Les fichiers texte du dossier du projet : `mesure_1000.txt`, `mesure_10000.txt`, `mesure_25000.txt`, `mesure_25000_q6.txt`, `gpu.csv`, `audit.txt`, `ui.txt` (et `ui_rapide.txt`).
- Le dossier `%APPDATA%\Godot\app_userdata\CITE\mesures` (le fichier `resume.txt` et les 3 fichiers `profil_….csv`), compressé en zip.
- Le dossier `%APPDATA%\Godot\app_userdata\CITE\gtest` (les captures), compressé en zip.
- Les deux pourcentages de processeur de l'étape 5, et la limite d'images.

Si une étape échoue ou affiche une erreur, envoie-moi simplement le fichier texte de cette étape : on regardera ensemble.
