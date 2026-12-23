# Lot L4 — Décisions prises pendant le bloc

Le propriétaire a demandé le lot L4 « de la même manière que le lot 3 » (16 déc. 2026) : un seul
bloc ; pour chaque décision, la recommandation est appliquée, numérotée à partir de D-92, avec sa
raison ; toutes sont reprises dans le rapport de lot. **Aucun test n'est lancé pendant le bloc** :
la série complète est faite à la fin du lot. Les sondes (`outils/sondes/`) ne sont pas des tests :
elles servent seulement à calibrer.

## I-04-01 — Logements typés et baux

| ID | Décision appliquée | Raison |
|---|---|---|
| D-92 A | Les logements d'un bâtiment ne sont pas sauvegardés : ils se calculent à partir de la géométrie et de la génération. Nombre total = arrondi(étages × largeur × profondeur × 6 ÷ capacité moyenne du mélange) ; répartition T1 / T2-T3 / T4-T5 selon la génération (30/50/20, 25/50/25, 20/45/35 %), au plus fort reste. Capacités : 2, 4 et 6 personnes. | `05_03` §C.1 ne donne que les types. Garder « 6 personnes par étage et par case » garde la capacité d'avant à ± 3 % (T-LOG-11) sans toucher aux bâtiments ni à la sauvegarde. |
| D-93 A | Loyer de marché = base × (0,7 + 0,15 × taille de référence du type : 1,5 / 3 / 5) × (0,6 + 0,9 × valeur foncière) × génération × (0,8 + 0,4 × qualité) × 0,5 en social. Base recalibrée de 1 100 à **905 €**. | La sonde `sonde_i0401.gd` donnait un taux d'effort médian de 0,24 avec 1 100 € contre 0,20 avant L4 (§O : ± 3 points). Avec 905 € : 0,201 à 0,208 sur 13 jours. |
| D-94 A | Un ménage qui arrive ou déménage prend le plus petit type vacant qui le loge (T1 pour 1–2 personnes, T2-T3 pour 3–4, T4-T5 pour 5–6), signe un nouveau bail au loyer de marché ; un ménage détaché qui reste dans le même bâtiment garde son type et son bail. | Règle de `05_03` §C.6 ; garder le bail d'une copie restée sur place évite une hausse de loyer qui ne correspond à aucun déménagement. |
| D-95 A | Une naissance, une mise en couple ou l'arrivée d'un conjoint n'ont lieu que si le logement a la place (capacité du type) ; sinon le couple cherche un logement assez grand, ou rien ne se passe. | `05_01` §C.8 (« place dans le logement ») ; sans cela T-LOG-05 serait faux (logement surpeuplé). |
| D-96 A | Révision mensuelle des baux, dans l'étape « fin de mois » existante (pas de nouvelle étape d'horloge) : loyer ← loyer de marché, borné à ± 3 % (± 1 % en social). Dans un bâtiment devenu social, un bail au-dessus du loyer social y passe directement. Un événement `loyer_modifie` par bâtiment dont le loyer moyen bouge d'au moins 0,5 %. | §C.5 ; une étape d'horloge en plus casserait `test_i0102` (ordre exact des étapes). Un événement par ménage noierait le bus. |
| D-97 A | Copies logées au-delà des logements de leur type (migration, ou déménagement sans vacance) : relogées dès le premier jour si un logement abordable convient, une copie à la fois ; sinon elles restent et sont reprises le lendemain. | `05_03` §L demande de ne perdre personne à la migration (population inchangée, T-LOG-13). |
| D-98 A | La croissance de la ville de test est un peu plus lente qu'avant L4 (5 047 habitants au jour 13 contre 5 517) ; c'est accepté et mesuré à la série de fin de lot. | Cause : un ménage ne s'installe plus que dans un logement **du bon type** (§C.6) ; avant, n'importe quelle place libre suffisait. La capacité totale ne limite pas (8 954 places). |

Ajouts sans décision : migration étape 7 (`save_migrations.gd`), clés de sauvegarde `hh_unit`,
`hh_rent`, `hh_lease_day` (absentes : type d'après la taille, bail signé au chargement),
`events.gd` : type `loyer_modifie` (sans bandeau).

## I-04-02 — Parcours de précarité et foyers

| ID | Décision appliquée | Raison |
|---|---|---|
| D-99 A | Un ménage « Hébergé » ou « Rue » n'a ni logement à lui, ni bail, ni agents (ses personnes deviennent sans agent). Foyer : son bâtiment est le foyer ; tiers : le bâtiment de l'hôte (sans logement compté) ; rue : aucun bâtiment (−1). | Les agents ont besoin d'un domicile pour leurs trajets. Garder un bâtiment pour les hébergés laisse la démographie et les quartiers fonctionner sans cas particulier. |
| D-100 A | « 1 mois de procédure » = 30 jours de jeu. | Les mois réels font 28 à 31 jours ; une durée fixe rend le délai vérifiable (T-LOG-08). |
| D-101 A | La dette locative est effacée à l'expulsion. | Sinon un ménage relogé repartirait aussitôt en impayé pour la même dette, et le parcours tournerait en boucle. |
| D-102 A | L'aide au logement est recalculée chaque jour (revenu, loyer, unités de consommation), ce qui couvre « à chaque changement ». Elle réduit le taux d'effort et augmente le reste à vivre. Elle est payée chaque jour au grand livre, nouvelle catégorie `aides_logement`, en euros réels convertis (`post_euros`). | `05_03` §C.7. La part réellement municipale se règle en 5.4 ; l'échelle des euros réels existe déjà (07_01 §6.4) et n'avait pas d'appelant. |
| D-103 A | Événements : `menage_en_difficulte` (entrée en Impayé ou Procédure), `sans_abri` (passage à la rue), et `expulsion_locative` pour la fin de procédure. `expulsion` reste l'évacuation d'un bâtiment. | Le résumé existant d'`expulsion` compte des immeubles évacués : y mêler les expulsions pour impayés le rendrait faux. |
| D-104 A | Évacuation d'un bâtiment : un ménage sans logement trouvé ne quitte plus la ville ; il va en foyer, chez un tiers ou à la rue. Les hébergés du bâtiment évacué vont à la rue. | `05_03` §G (`evict`). |
| D-105 A | Ordre à l'expulsion : relogement abordable (social d'abord), sinon foyer (celui qui a le plus de places), sinon tiers (probabilité 0,4 ; ménage de poids 1 ; hôte « Normal » qui a la place), sinon la rue. Les places en foyer vont par ancienneté à la rue. Un foyer au-delà de ses places (budget baissé, démoli) renvoie à la rue les derniers arrivés. | `05_03` §C.8 ne fixe pas l'ordre entre foyer et tiers ; le foyer est le dispositif public, le tiers une solution de repli. |
| D-106 A | Difficulté → Impayé dès qu'une dette existe (loyer non entièrement payé) ; Procédure → Difficulté quand les arriérés passent sous 1 mois. Un pas d'état par jour au plus. | Lecture directe du diagramme §C.8 ; un pas par jour rend les délais observables. |
| D-107 A | Le taux d'effort médian, le loyer médian et la part > 0,33 ne comptent que les ménages logés. | Un hébergé ou un sans-abri n'a pas de loyer : il ferait baisser l'effort médian à tort. |
| D-108 A | Sauvegarde sans états (avant L4) : l'ancien nombre de sans-abri devient autant de ménages d'une personne à la rue (adulte, profil modeste, sans emploi) ; la population augmente d'autant, ce qui est annoncé dans le rapport de chargement. | `05_03` §L. Avant L4, les sans-abri n'étaient pas comptés dans la population. |

Ajouts sans décision : clés de sauvegarde `hh_state`, `hh_since`, `hh_lodge` ; la réparation de
sauvegarde garde un ménage sans bâtiment s'il est à la rue ; Gestion, page Logement : tableaux
« Parcours des ménages » et « Aides au logement » ; `_homeless` et `_street` dérivés des ménages
(la formule fondée sur le chômage est retirée de `city_life.gd`).

## I-04-03 — Choix du logement et valeur foncière

| ID | Décision appliquée | Raison |
|---|---|---|
| D-109 A | Parmi les candidats (12 tirages par liste, logement vacant du bon type, loyer abordable), le choix se fait au hasard, chaque candidat pondéré par exp(score ÷ 0,25), et non « le meilleur score ». | La feuille de route prévoit « score et logit » ; `05_03` §C.6 dit « le meilleur l'emporte ». Le logit garde de la variété et limite la ségrégation excessive (risque nommé par la feuille de route, T-LOG-09 et T-LOG-10). |
| D-110 A | Plafond du logement social (1 600 € par UC) appliqué à toutes les recherches : arrivant (revenu estimé, UC de sa composition), ménage en place (son revenu, ses UC), couple formé (revenu donné, UC déduites de la taille). La liste `SOCIAL_PROFILES` ne sert plus au droit. | `05_03` §C.6 remplace l'éligibilité par profil. |
| D-111 A | Valeur foncière = valeur d'usage (formule d'avant, instantanée) × facteur de tension du quartier. Ce facteur va de 0,85 à 1,15 et se déplace d'au plus 2 % par jour vers 0,85 + 0,15 × tension. Tension = recherches visant le quartier ÷ logements vacants du quartier (au moins 1), bornée à 2 ; chaque bâtiment tiré par une recherche compte pour 1/12. Calcul une fois par jour, au début de l'étape « ménages », d'après les recherches de la veille. Facteurs et recherches de la veille sont sauvegardés. | `05_03` §C.9. Lisser toute la valeur case par case demanderait de sauvegarder 4 096 valeurs ; lisser le seul terme de tension suffit pour « pas de hausse sans demande ». Pas de nouvelle étape d'horloge (`test_i0102`). |
| D-112 A | Demande résidentielle = (ménages en recherche + demande d'arrivée) ÷ max(20, logements vacants) − 1. Demande d'arrivée = 120 ménages × attractivité, sans la borne des places libres. Ménages en recherche = recherches sans résultat de la veille + hébergés et sans-abri. L'impôt et les décisions s'appliquent ensuite, comme avant. | `05_03` §C.10. Avec la demande d'arrivée bornée par les places libres, une ville sans logement ne demanderait jamais de logements (blocage au départ d'une partie). |
| D-113 A | Chaque jour, le tiers des ménages dont l'identifiant tombe dans le tiers du jour fait ses comptes : chacun une fois par année démographique (3 jours). | `05_03` §F.1. Un tirage au hasard d'un tiers par jour laisserait 37 % des ménages sans examen en 3 jours, et T-LOG-03 (80 % en 3 jours) serait impossible. |
| D-114 A | Base du loyer abaissée de 905 à 850 €. Effort médian mesuré vers 0,22 (sonde `sonde_i0403.gd`), soit environ 2 points au-dessus d'avant L4. | Avec le score, un ménage ne prend plus le moins cher des candidats ; l'écart reste dans les ± 3 points de §O. |
| D-115 A | Motifs de déménagement : effort > 40 % (seul motif qui peut faire quitter la ville, comme avant) ; surpeuplement ; insalubre (hp < 40, ou ni eau ni électricité : l'état du jour, la durée de 2 jours n'est pas suivie) ; trajet d'un actif > 60 min (estimation déterministe, D-88 A) ; meilleure qualité (+0,2) à loyer comparable (≤ +5 %), avec la probabilité 0,05 à chaque examen annuel. | `05_03` §C.6. La durée d'une coupure n'est suivie que pour les entreprises (D-61 A) ; l'ajouter aux logements dépasse cette intervention. |

Ajouts sans décision : `quarter_counts()` (personnes et élèves par quartier, T-LOG-04) ;
`_demand[Z_RES]` garde l'ancienne formule sans `citizens` ; texte de la bascule en logement
social mis à jour (plafond de ressources).

## I-04-04 — Usure, abandon, condamnation, démolition

| ID | Décision appliquée | Raison |
|---|---|---|
| D-116 A | Usure de vacance : 1,5 PV par jour (et non 0,15) au-delà de 3 jours de vacance totale. Usure par l'âge : 0,02 PV par jour pour tous les bâtiments. | Avec 0,15 PV par jour, un immeuble neuf vide mettrait environ 470 jours à passer sous 30 PV : l'abandon (T-LOG-07) n'arriverait jamais dans une partie. Avec 1,5, il faut environ 50 jours de vacance totale, soit à peu près 17 années démographiques. |
| D-117 A | Entretien (+0,4 PV par jour) : un immeuble d'habitation est entretenu si au moins la moitié de ses logements est occupée. Les autres bâtiments gardent la règle d'avant (pas d'usure sociale, faible criminalité, eau et électricité). Le PV varie du solde entretien − usure. La suie ne s'efface que sur un bâtiment entretenu. | `05_03` §C.4. Le solde évite qu'un immeuble entretenu mais dans un quartier difficile ne perde ses PV à cause de l'ordre des calculs. |
| D-118 A | Pas de condition budgétaire propre au logement social : il suit la règle d'entretien des immeubles d'habitation. | Le grand livre n'a pas encore de budget du logement social ; une condition inventée ici serait reprise en 5.4. |
| D-119 A | L'évacuation d'un bâtiment condamné reste un appel direct (`set_occupancy` → `evict`) le jour même, et non un abonné du bus. L'événement `expulsion` publié par `evict` sert d'événement « évacuation ». | Le bus livre aux abonnés le lendemain ; T-OBL-07 demande l'évacuation le jour de la condamnation. |
| D-120 A | Un foyer d'hébergement démoli (outil ou effondrement) renvoie ses hébergés au parcours de précarité (autre foyer, tiers ou rue), comme un immeuble d'habitation. | Sans cela, des ménages garderaient pour logement un bâtiment disparu (INV-06). |
| D-121 A | Événements : `logement_degrade` quand le PV d'un immeuble d'habitation passe sous 60, 40 ou 20 (cause : vacance, criminalité et maladie, âge) ; `demolition` quand un bâtiment condamné est démoli. | `05_03` §J. Les seuils donnent au joueur le temps d'agir avant l'abandon (30) et la condamnation (10). |

Ajouts sans décision : `occupancy_rate(id)` (part des logements occupés) ; contrôle statique
« aucune écriture de `bad` » dans `test_i0404.gd` (T-LOG-07).

## I-04-05 — Corrections de fin de lot (après la première série)

La première série de fin de lot (code figé en d635b4d, étiquette `avant-serie-L4`) a montré des
défauts du lot. Ils sont corrigés ici avant la seconde série.

| ID | Décision appliquée | Raison |
|---|---|---|
| D-122 A | Au chargement d'une ancienne sauvegarde sans baux (loyer −1, migration étape 7), les baux sont signés après le recalcul des effets (valeur foncière, nuisances), par `sign_missing_leases()` appelé depuis la scène. | Signés pendant `load_data`, ils lisaient la valeur foncière de la ville chargée avant : deux chargements du même fichier donnaient des loyers différents (`test_i0111`, « état identique avec et sans sauvegarde automatique »). |
| D-123 A | Un ménage en impayé ou en procédure ne quitte plus la ville pour son taux d'effort ; il peut encore déménager vers moins cher. Le départ pour taux d'effort reste possible à l'état Normal ou Difficulté. | `05_03` §C.8 : seule la rue mène à un départ. Avec la règle d'avant (départ à 50 % par examen au-delà de 0,60), presque aucun ménage en impayé n'atteignait la procédure (T-LOG-08). |
| D-124 A | Les sans-abri (`_street`, `_homeless`) sont recomptés quand un ménage hébergé ou à la rue quitte la ville hors du parcours (chômage, étape 40), et une fois de plus à l'étape 60, après les étapes qui changent ces ménages. | T-LOG-08 « chaque jour, sans-abri = Σ personnes à la rue » : la démographie changeait ces ménages après le recompte de l'étape 30. |
| D-125 A | Le nombre de logements par type d'un bâtiment (`units_of`) est mémorisé par géométrie (étages, largeur, profondeur, génération). | Recalculé avec un tri à chaque appel, il coûtait plusieurs millisecondes par jour (relevé du marché, choix du logement, débordements). |
| D-126 A | Débordements de logements : si aucun ménage n'a pu être relogé, l'essai n'est pas refait chaque jour ; il reprend au prochain débordement et à chaque fin de mois (révision des baux). | Le relevé de tous les ménages (près de 8 ms) était refait chaque jour pour des ménages qui ne trouvaient rien. |

Correction sans décision : l'événement `logement_degrade` lisait un bâtiment sans clé `hp` comme
détruit (0) au lieu d'intact (100) : environ 650 immeubles publiaient chaque jour les trois seuils
(près de 2 000 événements par jour, et une part du surcoût de l'étape 60).
