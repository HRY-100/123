# Rapport d'intervention I-00-02 — Mesures sur le PC du propriétaire

Date : 10 décembre 2026. PC du propriétaire : i5-9300H, GTX 1050 Ti (pilote NVIDIA du 9 novembre 2021, Vulkan 1.2.186), Godot 4.7.2, Windows. Révision 17.

**Statut : close par décision du propriétaire, avec réserves** (§5). Les critères d'acceptation de la feuille de route (CSV de référence reçus, captures lisibles, valeurs reportées dans `07_02`) ne sont pas tous remplis.

## 1. Ce qui a été fait

- Outil `outils/tests/mesure_pc.gd` : ville de référence en 3 tailles (densité de zone 0, 1, 2), 60 s de chauffe puis 180 s enregistrées à × 8, temps réel de chaque image, rendu processeur et GPU, CSV et résumé. Météo fixée ; qualité automatique coupée et niveau fixé (`--qualite`) ; options lues avec ou sans `--`.
- Outil `outils/config_pc.ps1` : carte NVIDIA pour Godot et CITE.exe, mode d'alimentation « Performances élevées », annulable. Non testé sur la machine de travail (pas de Windows) ; une première exécution chez le propriétaire a affiché la carte et le pilote, puis s'est arrêtée sur un chemin de Godot erroné (corrigé).
- Réglages du panneau NVIDIA faits par le propriétaire pour Godot (performances maximales, filtrage hautes performances, cache des ombrages illimité).
- Aucun fichier du jeu modifié.

## 2. Mesures reçues (fichiers dans `journaux_I-00-02/`)

Toutes en fenêtre d'environ 1920 × 1080, résolution 3D 100 %.

- Essai 1 (profil 1 000) : faussé (mesure intégrée lancée pendant l'essai, pluie). Non retenu.
- Série 1, 22 h 08 à 22 h 26, anticrénelage 4×, **qualité automatique active** (niveau réel non enregistré) :
  - profil 1 000 (4 549 habitants à la fin) : 13,0 img/s, GPU 71,3 ms, rendu processeur 2,0 ms ;
  - profil 10 000 (15 877 habitants) : 19,4 img/s, GPU 48,4 ms puis saut à 96 ms au bout de 90 s ;
  - profil 25 000 (28 232 habitants) : 13,2 img/s, GPU 72,3 ms, rendu processeur 3,8 ms.
- `resume.txt` : un essai de 20 h 51 (profil 1 000) à 47 img/s, GPU 15,9 ms, réglages inconnus.
- Série 2, profil 25 000 qualité 0 : réglage changé dans le jeu pendant l'essai (qualité passée de 0 à 6). Non retenu.
- Série 2 complète (4 mesures, qualité fixée) : faite et validée par le propriétaire selon son message ; **fichiers non reçus**, valeurs non vérifiées.

## 3. Ce qui est établi

- **La carte graphique limite le jeu** dans tous les essais : 48 à 98 ms de GPU par image, contre 2 à 4 ms de rendu côté processeur, même à 28 000 habitants. Risque R4 confirmé.
- Démarrage complet en 7,6 à 8,8 s (objectif < 15 s). Mémoire statique 192 à 234 Mo.
- Les écarts entre essais (16 à 98 ms) viennent au moins en partie de la qualité automatique du jeu ; une baisse de fréquence en chauffe n'est ni démontrée ni exclue (suivi `nvidia-smi` non reçu).

## 4. Ce qui n'est pas établi

Aucune valeur de référence chiffrée n'est retenue pour remplacer les [PI] de `07_02_PERFORMANCES.md`. Le coût de la simulation sur ce PC (test_audit) n'est pas mesuré.

## 5. Réserves (à lever avant les interventions qui en dépendent)

1. Fichiers de la série 2 (4 `mesure_*.txt`, CSV `profil_*_q*.csv`, `gpu.csv`) : nécessaires pour I-01-02 (critère « mesures de I-00-02 disponibles ») et pour les seuils d'action du §11 de `07_02`.
2. `test_audit` sur le PC du propriétaire.
3. Captures de `test_ui` (25) et `test_ui_rapide` (3).
4. Fenêtre réduite (charge du processeur au premier plan et réduite) : nécessaire pour I-01-11.
5. Pilote NVIDIA de 2021 : mise à jour conseillée ; toute mesure faite après une mise à jour doit être refaite pour rester comparable.

## 6. Recommandation

Traiter le risque R4 (affichage) comme une priorité dès que les mesures de la série 2 sont reçues : les gains annoncés par la mesure intégrée du jeu (résolution 3D à 80 %, horizon lointain, anticrénelage, halo) sont à vérifier un par un avec `mesure_pc.gd`.
