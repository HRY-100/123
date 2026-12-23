# CITÉ — Guide de la version candidate (lot 5+, simulation v11)

Ce guide décrit ce que le lot 5+ (anciens lots 5 à 9) ajoute au jeu : les nouveaux écrans, les
réglages et ce qu'il faut savoir en jouant. Le détail de chaque choix est dans
`CITE_SIMULATION_SOCIETALE/rapports/L5P_DECISIONS.md` (décisions D-127 à D-276).

## Services publics

- **Accès par la route.** Clinique, école, commissariat et caserne servent les immeubles qu'ils
  atteignent par le réseau routier, plus seulement ceux qui sont dans un cercle.
- **Institutions.** Chaque équipement a des postes (médecins, enseignants, agents) pourvus par des
  habitants. Sans personnel, il sert moins bien ; les files d'attente se voient sur sa fiche.
- **Santé.** Chaque habitant a un état de santé. Les besoins de soins vont à la clinique de son
  immeuble ; sans clinique accessible, la santé baisse et des malaises surviennent.
- **Aides.** Aides nationales versées aux ménages (pension, allocation chômage pendant 24 mois de
  jeu, allocation enfant, revenu minimum) et aide d'urgence de la ville (un mois de loyer au plus
  pour un ménage en difficulté), plafonnée par le budget « Aide d'urgence ».
- **Pannes.** Électricité, eau et déchets peuvent tomber en panne (réglage « Pannes des réseaux »).

## Mobilité

- **Voitures des ménages.** Un ménage achète ou vend sa voiture selon son revenu et ses trajets ;
  le mode (voiture, bus, vélo, marche) se choisit trajet par trajet.
- **Lignes de bus.** Tarif, nombre de bus par ligne, correspondances.
- **Congestion par quartier.** Les bouchons ralentissent les trajets du quartier ; nouveaux motifs
  de déplacement (soins, démarches).
- **Logistique.** Les livraisons remplissent les stocks des commerces.

## Vie sociale et environnement

- **Satisfaction en sept dimensions** (logement, emploi, services, sécurité, environnement,
  mobilité, lien social), visible dans Gestion et sur la fiche des immeubles.
- **Liens et plaintes.** Les habitants se lient, se plaignent (bruit, pollution, stationnement,
  insécurité, campements, services) ; les plaintes non traitées deviennent des tensions.
- **Nouveaux équipements :** bibliothèque, salle des fêtes, maison des associations.
- **Climat simulé :** saisons, température, vent, pluie. Épisodes extrêmes (canicule, inondation,
  sécheresse) selon le réglage « Épisodes climatiques ».
- **Air et bruit persistants :** la pollution se déplace avec le vent et retombe lentement ;
  bruit de jour et de nuit ; sols et eau.

## Budget et politique (Gestion › Budget et politique)

- **Budget en sections**, tranches de dépenses, fiscalité appliquée avec un délai.
- **Politiques municipales** (rénovation thermique, médiateurs, plantations…) et **dilemmes**.
- **Administration :** chaque décision devient un dossier instruit par les agents municipaux ;
  le délai dépend de leur nombre (budget « Administration »).
- **Opinion** par groupe (jeunes, familles, actifs, retraités, précaires, entreprises) et par
  quartier ; consultations, pétitions, manifestations.
- **État de crise :** permet de monter un budget jusqu'à 200 % pendant une crise.
- **Tutelle :** après 6 mois de déficit, impôts relevés et bloqués, investissements gelés ;
  levée après 3 mois positifs. Après 12 mois de tutelle sans redressement : fin de partie
  (désactivable ; « Continuer en mode libre » est proposé).
- **Élections municipales :** listes de partis fictifs, campagne, sondages, débat, deux tours,
  conseil de 33 sièges ; vos promesses de campagne deviennent des objectifs de mandat.

## Rattrapage d'absence

En chargeant une partie depuis le menu, la ville vit pendant votre absence : un jour de jeu par
minute réelle, 30 jours au plus. Un écran d'attente montre la progression, puis un résumé
(population, trésorerie, naissances, décès, arrivées, départs, entreprises). Pendant le
rattrapage, aucune crise, aucun épisode climatique, aucun dilemme ni scrutin ne démarre.

## Réglages ajoutés (Paramètres › Jeu)

| Réglage | Valeurs | Par défaut |
|---|---|---|
| Décès liés aux incidents | Désactivés, Réduits, Réalistes | Réduits |
| Pannes des réseaux | Désactivées, Réduites, Normales | Réduites |
| Épisodes climatiques | Désactivés, Réduits, Normaux | Réduits |
| Fin de partie par faillite | Désactivée, Activée | Activée |
| Rattrapage d'absence | Désactivé, Activé | Activé |
| Élections municipales | Désactivées, mandat de 3, 6 ou 9 ans | 6 ans (18 jours de jeu) |

## Sauvegardes

Format v11. Toutes les anciennes sauvegardes (formats 1 à 11) se chargent ; les données absentes
d'une ancienne sauvegarde sont recréées au chargement (baux au loyer de marché, institutions,
climat, opinion avec 30 jours de grâce).

## Mesures à faire sur votre PC

Menu des tests, choix **P** : `test_perf` (T-PERF), `mesure_pc` (rendu, 3 min avec fenêtre),
`test_v11_simulation` 5 graines × 360 jours et `test_v11_endurance` 10 parties × 360 jours
(environ 1 h 30 en tout). Les résumés sont copiés dans le dossier des journaux
(`perf_v11.txt`, `mesure_pc_resume.txt`).
