# CITÉ — Phase 5.8 : Gouvernance et politique municipale

Rédigé le 10 décembre 2026. Base : révision 17, phases 1 à 4 et 5.1 à 5.7 validées. Décisions déjà prises qui s'appliquent ici :
- **P4** : grand livre `ledger.gd` (seul écrivain de la caisse, catégories, historique de 12 mois), horloge, bus d'événements, un seul écrivain par donnée.
- **P5.2** : impôt des entreprises = taux × chiffre d'affaires × 0,35 ; charges patronales hors budget municipal.
- **P5.4-D1** : aides nationales hors trésorerie ; programmes municipaux à l'échelle de jeu (`ECHELLE_SOCIALE`). **P5.4-D2** : postes publics (employeur « Ville »).
- **P5.5-D3** : tarif et fréquence des bus. **P5.6-D2, D3** : satisfaction en sept dimensions, plaintes et tensions ; `_mood` écrit par `social.gd`. **P5.7** : épisodes climatiques et leviers d'adaptation.

Aucun fichier source modifié.

**Notation.**
- `fichier.gd:ligne` désigne une fonction ou une donnée existante (lignes vérifiées sur la révision 17).
- **(nouveau)** marque une proposition.
- **[PI]** marque un paramètre initial à équilibrer.
- **[DÉC]** marque un point soumis au propriétaire (§P).

**Temps.**
- **Jour** : versement de 1/30 du bilan mensuel (existant), avancement des projets, opinion.
- **Mois de jeu** : clôture du budget, impôts, politiques, dette.
- **Mandat** : nombre de mois de jeu réglable (C.6).

**Modèle de temps (décidé par le propriétaire le 10 décembre 2026).**
- **Un jour dure 120 s** à vitesse × 1 (inchangé, `DAY_LENGTH`, `city_data.gd:66`) ; une heure de jeu dure 5 s ; vitesses × 1 à × 8 (`SPEEDS`, `city_data.gd:74`).
- **Vrais mois de 28 à 31 jours** et semaine de 7 jours (remplace les mois fixes de 30 jours, `DAYS_PER_MONTH`, `city_data.gd:68`). Les flux mensuels sont calculés selon le nombre de jours du mois ; l'index de mois aujourd'hui dérivé de `_last_day / DAYS_PER_MONTH` (`city_life.gd:225`) passe par une fonction de calendrier. Saisons selon les vrais mois.
- **Une année de vie dure 6 min** (3 jours de jeu, P5.1-D1 confirmée) : âges, durées vécues, mandats. De 0 à 50 ans : 5 h à × 1.
- **Date affichée sans année de calendrier** (« mardi 14 mars ») ; les années se comptent en années de vie (« An 4 du mandat »), pour éviter une contradiction visible entre les deux rythmes.
- **Le jeu continue fenêtre réduite** tant qu'il est ouvert.
- **Rattrapage d'absence** à l'ouverture d'une partie : 1 jour de jeu par minute d'absence, **plafonné à 30 jours**, simulé sans rendu par l'horloge (P4), ville en **mode prudent** (pas d'épisode climatique ni de crise, pas d'emprunt, impôts et budgets inchangés, aucune nouvelle politique), résumé « Pendant votre absence » ; réglage pour le désactiver. Coût à mesurer en phase 7.

---

## A. État actuel

| Élément | Code (révision 17) | Constat |
|---|---|---|
| Caisse | `_money` (`city_data.gd:937`, départ 50 000) ; chaque jour `_money += _last_net / 30` (`city_life.gd:193`) | Écrite aussi par `city_life.gd:521, 863`, `dispatch.gd:439`, `missions.gd:772`, `game_scene.gd:556, 568`, `city_data.gd:1116`, `diagnostics.gd:360` (outil de test) : pas de trace (GOV-01) |
| Bilan mensuel | `_monthly_flows` (`city_life.gd:103`) : impôts, commerce extérieur, `_subsidy` (l. 135), contrats (l. 136-138), entretien, logement social, emprunts | Calcul global, sans séparation fonctionnement / investissement |
| Paiement | `_pay` (`game_scene.gd:562`) : débit immédiat ou refus | Les investissements sont payés d'un coup à la pose (GOV-04) |
| Impôts | `_tax` par zone (`city_data.gd:828`, défaut 9) ; `_change_tax` borne 0–20 (`city_life.gd:848-849`) | Effet immédiat, sans délai ni réaction différée (GOV-02) ; **les dilemmes bornent à 25** (`missions.gd:784`) : incohérence |
| Budgets par service | `_budget` (`city_data.gd:830`) ; `_change_budget` borne 50–150 % (`city_life.gd:853-855`) | Correct (GOV-05) |
| Emprunts | `LOAN_AMOUNT 20 000`, `LOAN_MONTHS 24`, `LOAN_PAYMENT 1 000`, `LOAN_MAX 3` (`city_data.gd:531-537`) ; `_take_loan` (`city_life.gd:858`) | Correct (GOV-03) |
| Faillite | `_neg_months` (`city_data.gd:834`) : 3 mois d'alerte, à 6 mois **jeu à l'arrêt** (`city_life.gd:297-305`) | Fin brutale ; pas de gestion de crise (GOV-11) |
| Dilemmes et contrats | `missions._dilemmas` (`missions.gd:679`), `_choose` (l. 762) : argent, humeur, demande, contrats `[mois, montant, libellé]` (`city_data.gd:632`), impôts | Choix ponctuels, non paramétrables (GOV-06) ; écrivent directement `_money`, `_mood`, `_demand_bonus`, `_tax` |
| Humeur | `_mood` ± 0,15, −25 % par mois (`city_life.gd:232`) | Pas par groupe ni par quartier (GOV-07) |
| Dotation | `_subsidy = 900 × clamp(1 − pop / 1500)` (`city_life.gd:135`) | Correct (GOV-12) |
| Élections, administration, participation | — | Absents (GOV-08 à GOV-10) |
| Texte | Dilemme « canicule » : « Météo-France annonce 39 °C » (`missions.gd:699`), tiré au hasard en été | Nomme un organisme réel ; sans lien avec la météo simulée (5.7) |

---

## B. Objectifs fonctionnels

1. **Budget** séparant recettes récurrentes, fonctionnement, investissement, dette et réserves ; chaque décision produit une écriture traçable (grand livre).
2. **Fiscalité** par assiette et par contribuable, avec délais et réactions des ménages et des entreprises.
3. **Politiques publiques paramétrables** (logement, transport, prévention, rénovation, environnement, développement économique) : coût, cible, durée, indicateurs attendus, résultat mesuré.
4. **Administration** : services municipaux avec effectifs, capacités et délais ; une décision demande budget, personnel et délai.
5. **Opinion** par groupe et par quartier, à partir des résultats observés et perçus ; **élections** à calendrier réglable.
8. **Vie politique** (demande du propriétaire) : partis fictifs à directions municipales, promesses mesurables, candidat créé par le joueur, vote selon les revendications réelles, événements politiques.
9. **Direction du mandat et fin de partie** : la liste élue fixe les objectifs du mandat ; une défaite électorale ne termine pas la partie ; **seule condition de fin : la faillite durable** (12 mois sous tutelle sans redressement, P5.8-D7).
6. **Participation et contestation** : consultations, pétitions, manifestations, sans modèle idéologique.
7. **Gestion de crise** : état d'urgence, priorités, retour à la normale.

---

## C. Règles de simulation

### C.1 Budget en sections [DÉC P5.8-D1]

Recommandation : le grand livre (P4) range chaque écriture dans une **section** et une **catégorie**.

| Section | Catégories |
|---|---|
| Recettes de fonctionnement | impôt des ménages, impôt foncier, impôt des entreprises, recettes du bus (5.5), dotation (`_subsidy`), commerce extérieur (`_trade_net`), récompenses |
| Dépenses de fonctionnement | entretien des services, salaires publics (5.4), éclairage, logement social, aides municipales (5.4), politiques (part annuelle), sinistres |
| Investissement | constructions de services, routes, projets de politiques (C.3) |
| Dette | emprunts reçus, mensualités |
| Réserves | excédent mis de côté par le joueur (réserve d'urgence) |

- **Épargne brute** = recettes − dépenses de fonctionnement (indicateur principal de santé financière).
- **Investissement par tranches** : un équipement qui coûte plus de 5 000 [PI] est payé en tranches égales pendant son chantier (`b.build`, existant), au lieu d'un débit total à la pose. Le joueur voit l'**engagement** (reste à payer). Les petits coûts restent payés tout de suite (`_pay`). Une tranche non payable suspend le chantier (pas de dette cachée).
- **Clôture mensuelle** : rapport par section, publié (`BudgetAllocated` au début, `budget` à la fin, format P4).
- Le versement quotidien de 1/30 du bilan (`city_life.gd:193`) est conservé et passe par le grand livre.

### C.2 Fiscalité

**Assiettes** [PI] :

| Impôt | Assiette | Payé par | Remplace ou complète |
|---|---|---|---|
| Impôt des ménages | personnes logées × (0,6 + foncier) (existant, `city_life.gd:123-124`) | ménages | existant |
| Impôt foncier (nouveau) | valeur foncière × surface des bâtiments | propriétaires : bailleurs (répercuté dans les loyers à la révision du bail, plafonnée à 3 % par mois, 5.3) et entreprises | nouveau, taux par défaut bas (3) pour ne pas changer l'équilibre |
| Impôt des entreprises | taux × chiffre d'affaires × 0,35 (5.2) | entreprises | 5.2 |

- Taux par zone de 0 à 20 (borne unique : les dilemmes passent aussi par `_change_tax`, ce qui corrige l'incohérence 20 / 25).
- **Délais et réactions** :
  - Effet sur la caisse au mois suivant (pas le jour même).
  - **Ménages** : l'impôt entre dans leur budget (5.2) ; un taux au-dessus de la moyenne de départ (9) réduit l'attractivité de 2 % par point [PI] après un mois (5.1) et pèse sur la dimension finances (5.6).
  - **Entreprises** : impôt dans leurs charges (5.2) ; un taux élevé baisse la probabilité de reprise des locaux vacants de 5 % par point [PI].
- Événement `TaxRateChanged` avec l'ancien et le nouveau taux.

### C.3 Politiques publiques comme données [DÉC P5.8-D2]

Recommandation : les politiques sont des **enregistrements de données** (nouveau, `policies.gd`), plus du code au cas par cas.

```
Policy = {id, domaine, nom, coût_initial, coût_mensuel, cible (ville | quartier | groupe),
          durée (mois), prérequis (service, effectif, budget), effets (crochets), indicateurs_attendus}
```

- **Crochets** : chaque module expose des paramètres modifiables par une politique, sans que la politique écrive ses données (règle d'un seul écrivain). Exemple : `housing.set_param("subvention_renovation", quartier, montant)`.
- **Cycle** : proposée → instruite (administration, C.4) → active → terminée ; à la fin, **résultat mesuré** = écart des indicateurs attendus entre le début et la fin, comparé à une projection sans la politique (tendance des 30 jours précédents) [PI]. Publie `PolicyStarted` puis `PolicyOutcomeMeasured`.

**Catalogue de départ** [PI pour tous les montants] :

| Domaine | Politique | Effet (crochet) | Indicateur attendu |
|---|---|---|---|
| Logement | Subvention à la rénovation | Prise en charge de 50 % des rénovations dans la cible (5.3) | Qualité, PV moyens |
| Logement | Construction de logements sociaux | Bâtiments sociaux commandés (5.3) | Ménages éligibles logés |
| Social | Plafond de l'aide d'urgence | Budget de AIDE_URGENCE (5.4) | Impayés, expulsions |
| Transport | Gratuité ou tarif réduit | Tarif bus (5.5) | Part modale bus, congestion |
| Transport | Zone à faibles émissions | Voitures anciennes interdites dans la cible : coût voiture + 30 % (5.5) | Air, part voiture |
| Prévention | Médiateurs de quartier | Criminalité − 15 % dans la cible (5.4) | Criminalité, agressions |
| Environnement | Plantations | Verdure + 0,2 dans la cible (5.7) | Air, chaleur |
| Environnement | Désimperméabilisation et bassins | Perméabilité, risque d'inondation − 50 % (5.7) | Risque d'inondation |
| Environnement | Dépollution des sols | Sols ramenés sous 0,2 (5.7) | Cases constructibles |
| Rénovation | Rénovation thermique | Facteur de chauffage de l'ancien ramené à 1,0 (5.7) | Émissions de chauffage |
| Économie | Aide à l'installation | Reprise des locaux vacants + 50 % dans la cible (5.2) | Locaux vacants, emplois |
| Vie sociale | Fête de quartier | Événement collectif (5.6) | Cohésion |

- Les **dilemmes** de `missions.gd` restent la couche de récit : leurs effets sont des appels à ces politiques, au grand livre, à `social.add_mood` et à `_change_tax`. Le dilemme « canicule » est déclenché par `HeatwaveStarted` (5.7) et son texte parle du « service météo » au lieu de nommer un organisme réel.

**Travaux** : les politiques de travaux (rénovation, logements sociaux, plantations, bassins, dépollution) créent des **commandes publiques**. Un nouveau type d'entreprise « Bâtiment et travaux » (ajouté à l'industrie, `TYPES`, `economy.gd:18`) les exécute : il recrute pour un chantier (5.2) et facture la ville par tranches (C.1). C'est le test d'acceptation du cahier §9.

### C.4 Administration

- Quatre **services municipaux** (nouveau) : Urbanisme, Technique, Social, Finances. Chacun a des postes publics (P5.4-D2) : 2 agents par tranche de 2 000 habitants [PI], et une capacité de **dossiers par mois** = agents × 4 [PI].
- Chaque politique et chaque projet d'investissement de plus de 5 000 demande un dossier au service compétent ; délai d'instruction = file ÷ capacité, au moins 3 jours [PI].
- Un service sous-doté retarde les politiques ; un indicateur « délai d'instruction moyen » le montre.
- Les budgets par service (`_budget`) gardent leur rôle pour les institutions de 5.4 ; les services administratifs ont leur propre ligne de budget.

### C.5 Opinion par groupe et par quartier [DÉC P5.8-D3]

Recommandation : une **approbation** par (groupe, quartier).

- **Groupes** [PI] : jeunes (18–29 ans), familles (ménages avec enfants), actifs sans enfants, retraités, ménages précaires (états Difficulté et au-delà, 5.3), commerçants et chefs d'entreprise (5.2).
- **Approbation** :
  ```
  appro = 0,5 + Σ_dim poids_groupe(dim) × (perçu(dim) − 0,5) + humeur + effets_récents
  ```
  - `perçu(dim)` = satisfaction de la dimension (5.6) lissée sur 30 jours, avec un **biais de récence** : les changements des 10 derniers jours comptent double [PI].
  - Poids par groupe : par exemple, finances et logement pèsent plus pour les précaires, services (école) pour les familles, sécurité et santé pour les retraités, impôt et clients pour les commerçants [PI].
  - `humeur` = `_mood` (décisions, 5.6), commun à tous.
  - `effets_récents` : décisions visibles (impôt + 0,02 par point de baisse, − 0,02 par point de hausse), tensions et plaintes du quartier (5.6), crises bien ou mal gérées (C.8) [PI].
- **Approbation générale** = moyenne pondérée par la population.
- L'approbation juge des **résultats** ; les partis et le vote sont décrits en C.6, sans étiquette idéologique nationale.

### C.6 Vie politique : partis, candidats, promesses, élections [DÉC P5.8-D2, réponse du propriétaire du 10 déc.]

Demande du propriétaire (10 déc.) : plusieurs partis avec des directions politiques et des promesses électorales prédéfinies ; création d'un candidat par le joueur, avec réglage de sa direction et choix de ses promesses ; événements politiques ; élection par les habitants **en fonction de leurs revendications réelles**.

Le cahier §9 demande d'« éviter la modélisation idéologique détaillée ». Pour respecter les deux : les directions politiques portent **uniquement sur des choix municipaux concrets** (impôts, logement, transport, environnement, sécurité, social, économie), jamais sur des étiquettes nationales ; les partis sont **fictifs** et ne reprennent le nom d'aucun parti réel.

**Directions politiques.** Sept axes municipaux, chacun de −1 à +1 :

| Axe | −1 | +1 |
|---|---|---|
| Fiscalité | Moins d'impôts, moins de dépenses | Plus de services, plus d'impôts |
| Logement | Laisser faire le marché | Logement social et encadrement |
| Transport | Priorité à la voiture | Priorité au transport collectif et au vélo |
| Environnement | Priorité au développement | Priorité à la protection |
| Sécurité | Prévention et médiation | Plus de moyens de police |
| Social | Aides ciblées et limitées | Aides larges |
| Économie | Attirer les entreprises (exonérations) | Encadrer l'activité (nuisances, emplois locaux) |

**Partis prédéfinis** (noms fictifs provisoires, vérifiés pour ne pas reprendre un parti réel) [PI] :

| Parti | Direction dominante |
|---|---|
| Ville Prospère | Fiscalité −0,7, Économie −0,8, Transport −0,4 |
| Cité Durable | Environnement +0,9, Transport +0,8, Économie +0,3 |
| Solidarité Urbaine | Logement +0,8, Social +0,8, Fiscalité +0,5 |
| Union des Quartiers | Proximité : Sécurité −0,4, Social +0,3, valeurs modérées sur les autres axes |
| Sécurité et Proximité | Sécurité +0,8, Fiscalité −0,3, Environnement −0,2 |

Chaque parti a une liste de promesses typiques tirée de sa direction. Un parti ne se présente que si la ville a au moins 1 000 habitants [PI] ; au-dessous, élection à liste unique ou désactivée.

**Promesses électorales.** Catalogue prédéfini (nouveau), chaque promesse étant **mesurable** et reliée à une politique (C.3) ou à un paramètre :

| Promesse (exemples) [PI] | Critère de réussite | Axe |
|---|---|---|
| Baisser l'impôt des ménages de 2 points | Taux − 2 tenu jusqu'à la fin du mandat | Fiscalité − |
| Construire N logements sociaux | N logements sociaux livrés | Logement + |
| Rendre le bus gratuit | Tarif 0 pendant au moins la moitié du mandat | Transport + |
| Ouvrir un commissariat ou des médiateurs | Équipement ou politique active | Sécurité ± |
| Planter des arbres dans K quartiers | Verdure + 0,2 dans K quartiers | Environnement + |
| Réduire le chômage sous X % | Chômage < X % à la fin du mandat | Économie |
| Résorber la liste d'attente scolaire | Liste d'attente nulle | Social + |
| Aucune hausse d'impôt | Aucun taux augmenté | Fiscalité − |

- État d'une promesse pendant le mandat : en cours, tenue, compromise, abandonnée ; affiché au joueur.
- **Crédibilité** d'un candidat sortant = part des promesses tenues du mandat précédent ; d'un nouveau candidat = cohérence de ses promesses avec sa direction (une promesse contraire à sa direction coûte 0,1 de crédibilité) [PI].

**Le candidat du joueur.** En début de partie (et avant chaque élection), le joueur :
- choisit un parti prédéfini, **ou crée son candidat** : nom, nom de liste, direction sur les sept axes (curseurs), 3 à 5 promesses choisies dans le catalogue ;
- peut changer ses promesses avant chaque campagne (changer souvent de direction réduit la crédibilité de 0,05 par axe déplacé de plus de 0,5) [PI].

**Revendications réelles.** Chaque jour, pour chaque (groupe, quartier) de C.5, les revendications sont calculées **depuis la simulation**, sans tirage :
- écart de chaque dimension de satisfaction (5.6) à 0,6 [PI], pondéré par les poids du groupe ;
- problèmes précis : chômage du quartier, taux d'effort, liste d'attente scolaire, attente à la clinique, congestion, pollution, bruit de nuit, criminalité, plaintes et tensions actives (5.6), pétitions (C.7) ;
- les trois revendications les plus fortes sont affichées par quartier (« Logement trop cher », « Bruit de l'avenue », « Manque de places à l'école »).

**Vote** (pour chaque groupe et quartier, à l'élection) :
```
score(liste) = 0,35 × bilan + 0,35 × réponse_aux_revendications + 0,2 × proximité + 0,1 × crédibilité   [PI]
```
- `bilan` : pour la liste sortante, l'approbation (C.5) et la part de promesses tenues ; pour les autres, 0,5.
- `réponse_aux_revendications` : correspondance entre les promesses de la liste et les revendications du groupe dans le quartier (une promesse « logements sociaux » répond à « Logement trop cher »).
- `proximité` : distance entre la direction de la liste et les préférences du groupe, tirées des préférences légères de 5.6 (prix → fiscalité, transport → transport, bruit → environnement…) et de sa situation (précaires → social, commerçants → économie).
- Choix par logit entre les listes ; **participation** de 40 à 75 % selon la cohésion, l'âge et l'intensité des revendications [PI].
- **Mode de scrutin** [DÉC P5.8-D5] : recommandation, deux tours (inspiré du scrutin municipal) : élue au premier tour une liste à plus de 50 % ; sinon, second tour entre les listes au-dessus de 10 %, une semaine de jeu plus tard. Option plus simple : un seul tour, la liste en tête gagne.
- **Conseil municipal** : sièges répartis entre les listes (moitié des sièges à la liste gagnante, le reste à la proportionnelle) [PI]. Une opposition forte (> 40 % des sièges) rend les consultations plus fréquentes et les manifestations plus probables, sans bloquer le budget.

**Calendrier.** Mandat par défaut de 6 années de vie (36 min à × 1), réglable 3, 6 ou 9 ans, ou élections désactivées (décision du 10 déc.). La **campagne** commence 6 jours de jeu (2 années de vie, 12 min) avant le scrutin.

**Événements politiques** (tous déclenchés par l'état réel de la simulation) [PI] :

| Événement | Déclenchement | Effet |
|---|---|---|
| Ouverture de la campagne | 6 jours avant le scrutin | Listes et programmes publiés |
| Sondage | Chaque semaine de jeu pendant la campagne, chaque mois sinon | Intentions de vote par quartier (avec marge d'erreur de ± 3 points) |
| Débat | Milieu de campagne | Les promesses qui répondent aux 3 revendications majeures de la ville gagnent + 0,05 |
| Promesse tenue, promesse abandonnée | Critère atteint ou devenu impossible | Crédibilité ± |
| Ralliement d'une association | Associations (5.6) dont la revendication est reprise par une liste | + 0,03 dans le quartier |
| Candidature d'un nouveau parti | Revendication forte (> 0,5) qu'aucune liste ne reprend, ville > 5 000 habitants | Nouvelle liste centrée sur cette revendication |
| Démission d'un adjoint | Approbation générale < 0,3 pendant 30 jours | Humeur − 0,02 |
| Résultat | Scrutin | `ElectionHeld`, résultats par quartier et par groupe |

**Résultat.**
- **Réélection** : bonus de mandat (+ 0,05 d'humeur pendant 3 mois) ; les promesses du nouveau mandat deviennent les objectifs affichés.
- **Défaite de la liste du joueur** : **pas de fin de partie** (décision P5.8-D6 du 10 déc.). La liste gagnante, quelle qu'elle soit, **donne la direction politique du mandat** (C.6 bis).

### C.6 bis Direction politique du mandat [DÉC P5.8-D6]

Le joueur continue de gérer la ville pendant tout le jeu. À chaque élection, le parti ou le candidat élu fixe la direction à suivre :
- **Objectifs du mandat** : les promesses de la liste élue deviennent les missions principales, affichées dans le panneau des missions existant (`missions.gd`, `MAX_MISSIONS 3`, l. 6, porté à 5 pour le mandat [PI]), avec leur critère et leur échéance (fin du mandat).
- **Missions dérivées de la direction** : chaque mois, une mission secondaire est tirée de la direction de l'élu et des revendications du moment (par exemple, direction « Transport + » et revendication « congestion » : « Créer une ligne de bus dans le quartier de la Gare ») [PI].
- **Cohérence** : une décision conforme à la direction de l'élu (sens de l'axe concerné) donne + 0,01 d'approbation chez ses électeurs ; une décision contraire coûte − 0,02 chez eux et − 0,03 de crédibilité au parti élu [PI]. Rien n'est interdit : le joueur reste libre, il en assume l'effet politique.
- **Bilan** : à l'élection suivante, le bilan jugé par les habitants est celui du parti élu (promesses tenues, approbation), donc le résultat du travail du joueur.
- **Si la liste du joueur perd** : message « Nouvelle majorité : <parti> », les objectifs changent ; le joueur pourra présenter de nouveau sa liste (ou en créer une autre) à l'élection suivante.
- **Score de mandat** (nouveau) : part des objectifs du mandat atteints ; historique affiché dans l'onglet Politique.

### C.7 Participation et contestation

| Forme | Déclenchement [PI] | Effet |
|---|---|---|
| Consultation | Lancée par le joueur sur une politique ou un projet (coût 1 000, durée 5 jours) | Participation selon la cohésion ; si le joueur suit l'avis majoritaire, approbation + 0,03 dans les quartiers consultés ; sinon − 0,03 |
| Pétition | Plainte non résolue depuis 15 jours (5.6) | Demande affichée ; si satisfaite en 30 jours, tension levée et approbation + 0,02 |
| Manifestation | Tension forte et approbation d'un groupe < 0,3 dans un quartier | Rue bloquée 1 jour (5.5), humeur − 0,02, `NeighborhoodComplaint` aggravée |
| Associations | Adhérents (5.6) | Participation aux consultations × 1,5 |

### C.8 Gestion de crise [DÉC P5.8-D4]

Recommandation : un **état de crise** que le joueur déclare, et une **mise sous tutelle** à la place de l'arrêt du jeu.

- **Déclaration** possible lors d'une canicule, d'une inondation (5.7), d'une épidémie (risque sanitaire élevé, 5.7), de pannes longues (5.4) ou de difficultés financières : `CrisisDeclared`.
- **Effets** : budgets des services liés modifiables sans délai et jusqu'à 200 % [PI] ; priorité des secours et des réparations ; communication (approbation + 0,03 si la crise se termine en moins de 7 jours, − 0,03 au-delà) [PI].
- **Fin** : critères de retour à la normale (épisode terminé, pannes réparées, solde positif) ; `CrisisEnded`.
- **Tutelle financière** (remplace l'arrêt à 6 mois de solde négatif, `city_life.gd:299-301`) : impôts relevés de 2 points et bloqués, nouveaux investissements gelés, politiques suspendues sauf les aides ; levée après 3 mois de solde positif. Le jeu continue. L'alerte à 3 mois est gardée.

### C.9 Conditions de fin de partie [DÉC P5.8-D4, ajout demandé par le propriétaire le 10 déc.]

**Une seule condition de fin de partie** (P5.8-D7, décidé le 10 déc.) : la faillite durable. Réglage « Fin de partie par faillite » : activée par défaut, désactivable.

| Condition | Déclenchement | Par défaut |
|---|---|---|
| Défaite électorale | — | **Ne termine jamais la partie** (P5.8-D6) : la liste élue donne la direction du mandat (C.6 bis) |
| **Faillite durable** | Tutelle (C.8) sans retour à un solde positif pendant 12 mois de jeu | Activée |

- Alertes avant la fin : à 6 et à 10 mois de tutelle sans redressement.
- À la fin : écran de bilan (mandats, promesses tenues, population, budget, indicateurs par dimension), puis choix : recharger une sauvegarde, continuer en **mode libre** (sans élection ni fin), ou nouvelle partie.
- Le mode « bac à sable » désactive la fin par faillite.

---

## D. Données nécessaires

| Donnée | Valeur | Source |
|---|---|---|
| Seuil de paiement par tranches | 5 000 | [PI] |
| Impôt foncier | taux par défaut 3 | [PI] |
| Réactions fiscales | 2 % et 5 % par point | [PI] |
| Catalogue de politiques | C.3 | [PI] |
| Services administratifs | 2 agents par 2 000 habitants ; 4 dossiers par agent | [PI] |
| Groupes et poids d'opinion | C.5 | [PI] |
| Mandat | 6 années de vie (36 min à × 1) | décision du propriétaire (10 déc.) |
| Emprunts | `city_data.gd:531-537` | existant |
| Dotation | `city_life.gd:135` | existant |

Aucune source externe n'est citée.

---

## E. Structures et identifiants

| Structure | Clé | Champs | Sauvegardé |
|---|---|---|---|
| Grand livre (P4) | écriture | section, catégorie, montant, cause, jour | mois courant et historique de 12 mois oui |
| Engagement d'investissement (nouveau) | `bid` | total, payé, tranches restantes | oui |
| Politique (nouveau) | `pol_id` (registre) | modèle (catalogue), cible, état, début, fin, valeurs de départ des indicateurs | oui |
| Dossier administratif (nouveau) | `dossier_id` | service, objet, dépôt, échéance | oui |
| Opinion | (groupe, quartier) | approbation, perçu lissé par dimension | oui (lissage) |
| Parti (nouveau) | `party_id` | nom, direction (7 axes), promesses typiques, prédéfini ou créé par le joueur | oui |
| Candidat et liste | `party_id` | nom, promesses du mandat, crédibilité, sièges | oui |
| Promesse (nouveau) | (`party_id`, promesse) | critère, état, échéance | oui |
| Revendications | (groupe, quartier) | trois principales, intensités | non (recalculées) |
| Élection | numéro | date, tours, résultats par liste, quartier et groupe, participation | historique oui |
| Conditions de fin | ville | réglages, alertes en cours | oui |
| Contestation | `cid` (registre, comme les plaintes de 5.6) | type, quartier, état | oui |
| Crise (nouveau) | `crisis_id` | type, début, critères, budgets d'urgence | en cours oui |
| Tutelle | ville | début, mois positifs | oui |

---

## F. Algorithmes et calculs

**Ordre dans l'horloge (P4).**
- 20 économie ; 30 ménages (impôts payés avec le budget) ; … ; 70 indicateurs ; 75 environnement (5.7).
- 78 (nouveau) gouvernance (jour) : avancement des dossiers, tranches d'investissement, opinion, revendications, état des promesses, contestations, critères de crise et de fin de partie.
- 79 (nouveau) gouvernance (mois) : clôture du budget, effets fiscaux différés, coûts mensuels des politiques, mesure des résultats, élection si échéance.
- 80 interface.

**Mesure du résultat d'une politique.** Projection sans politique = valeur au début + pente des 30 jours précédents × durée ; résultat = valeur finale − projection. Affiché avec la mention « estimation ».

---

## G. Fonctions existantes à modifier

| Fonction | Lieu | Changement |
|---|---|---|
| Versement quotidien | `city_life.gd:193` | Via le grand livre, ventilé par section |
| `_monthly_flows` | `city_life.gd:103` | Ventilation par catégorie ; impôt foncier ; salaires publics ; recettes du bus |
| `_month_update` | `city_life.gd:223` (emprunts l. 226-228, contrats l. 229-231, humeur l. 232) | Clôture du grand livre ; politiques ; les contrats deviennent des politiques à durée |
| Faillite | `city_life.gd:297-305` | Tutelle au lieu de l'arrêt ; alerte à 3 mois gardée |
| Cambriolages sans module de secours | `city_life.gd:521` | Via le grand livre (sinistres) |
| `_change_tax` | `city_life.gd:848` | Effet différé, réactions, `TaxRateChanged` ; borne unique 0–20 |
| `_change_budget` | `city_life.gd:853` | Budgets d'urgence en crise (jusqu'à 200 %) |
| `_take_loan` | `city_life.gd:858` | Via le grand livre (section dette) ; refusé sous tutelle |
| `_pay` | `game_scene.gd:562` | Enveloppe du grand livre ; tranches au-delà de 5 000 |
| Annulation | `game_scene.gd:556` | Remboursement via le grand livre |
| `_reward` | `city_data.gd:1115` | Via le grand livre (récompenses) |
| `_choose` | `missions.gd:762` (argent l. 772, humeur l. 775, impôts l. 783-784) | Appels aux politiques, au grand livre, à `social.add_mood`, à `_change_tax` |
| `_dilemmas` | `missions.gd:679` (canicule l. 699) | Canicule déclenchée par la météo simulée ; texte sans organisme réel |
| `dispatch._theft_loss` | `dispatch.gd:439` | Via le grand livre (déjà prévu en P4) |
| Outil de test | `diagnostics.gd:360` | Écriture de test via le grand livre (catégorie « test ») |

---

## H. Nouveaux fichiers

| Fichier | Rôle | Écrit |
|---|---|---|
| `ledger.gd` | Déjà prévu (P4) ; ajoute sections, engagements, réserves | caisse |
| `policies.gd` | Catalogue, cycle de vie, crochets, mesure des résultats | politiques |
| `governance.gd` | Administration, opinion, contestations, crises, tutelle, conditions de fin | dossiers, opinion, crises |
| `politics.gd` (nouveau) | Partis, candidats, promesses, revendications, campagne, scrutin, conseil municipal | partis, promesses, résultats |

---

## I. Interactions avec les autres systèmes

| Dimension | Sens | Contenu |
|---|---|---|
| Démographie (5.1) | ← → | Groupes d'âge ; impôts → attractivité |
| Économie (5.2) | ← → | Impôt des entreprises et foncier ; commandes publiques (Bâtiment et travaux) ; aide à l'installation |
| Logement (5.3) | ← → | Impôt foncier répercuté dans les loyers ; rénovation ; logements sociaux |
| Services (5.4) | ← → | Budgets, effectifs, aides municipales, crises de pannes |
| Mobilité (5.5) | ← → | Tarifs, fréquences, zone à faibles émissions ; manifestations qui bloquent une rue |
| Vie sociale (5.6) | ← → | Dimensions perçues, plaintes, pétitions, associations, `_mood` |
| Environnement (5.7) | ← → | Plantations, bassins, dépollution, rénovation thermique ; crises climatiques |

---

## J. Événements déclencheurs

Format P4 : `kind/day/src/ids/vals/cause/text`.

| Événement (cahier §9) | Émis par | Quand |
|---|---|---|
| `BudgetAllocated` | ledger | Début de mois (budgets par section) ; changement de budget d'un service |
| `TaxRateChanged` | governance | Changement de taux |
| `PolicyStarted` | policies | Fin d'instruction, début de la politique |
| `PolicyOutcomeMeasured` | policies | Fin de la politique (et à mi-parcours pour les longues) |
| `ElectionHeld` | governance | Chaque tour de scrutin |
| `CampaignStarted`, `PollPublished`, `PromiseKept`, `PromiseBroken`, `PartyFounded` (nouveaux) | governance | C.6 |
| `GameOver` (nouveau) | governance | Une condition de fin de partie est remplie (C.9) |
| `CrisisDeclared` | governance | Déclaration ; `CrisisEnded` et `TutelleStarted`, `TutelleEnded` (nouveaux) |
| `ConsultationHeld`, `PetitionFiled`, `ProtestHeld` (nouveaux) | governance | C.7 |

---

## K. Conséquences immédiates et différées

| Cause | Immédiat | Différé |
|---|---|---|
| Subvention à la rénovation | Dossier, puis tranches payées | Chantiers, embauches dans Bâtiment et travaux, qualité des logements en hausse, approbation des ménages concernés |
| Hausse d'impôt | Message | Recettes au mois suivant ; attractivité et reprises en baisse ; approbation en baisse |
| Gratuité du bus | Recettes du bus à 0 | Report modal, moins de congestion, approbation des jeunes et des précaires |
| Administration sous-dotée | File de dossiers | Politiques retardées |
| Crise bien gérée | Budgets d'urgence | Approbation en hausse |
| Solde négatif 6 mois | Tutelle | Impôts relevés, investissements gelés, puis retour à la normale |

---

## L. Sauvegardes et migrations

- **v11** ajoute : grand livre (déjà P4) avec sections, engagements, politiques, dossiers, opinion, historique électoral, contestations, crises, tutelle.
- **Migration v10 → v11** :
  - Grand livre initialisé avec le solde (P4) ; historique vide.
  - Contrats en cours (`_contracts`) convertis en politiques « contrat » de même durée et même montant.
  - Opinion : toutes les approbations à `0,5 + _mood`.
  - Impôt foncier à 3 ; les loyers ne le répercutent qu'aux révisions de bail suivantes.
  - Une ville en faillite (`_neg_months ≥ 6`) est chargée sous tutelle au lieu d'être à l'arrêt.
  - Élections : premier scrutin un mandat après le chargement ; le joueur choisit ou crée son parti au premier chargement ; partis prédéfinis créés.
  - Conditions de fin : réglages par défaut ; une ancienne partie ne peut pas se terminer dans ses 30 premiers jours après migration.

---

## M. Interfaces et indicateurs

- **Onglet Budget** (Gestion) : sections, épargne brute, déficit, dette, réserves, engagements, dépenses par politique, exécution des investissements (payé ÷ engagé).
- **Onglet Politiques** (nouveau) : catalogue, en cours (état, coût, cible, indicateurs attendus), résultats mesurés.
- **Onglet Opinion** (nouveau) : approbation générale, par groupe et par quartier (carte), participation, écarts territoriaux, prochaine élection.
- **Onglet Politique** (nouveau) : partis et directions (graphique à sept axes), promesses et leur état, revendications par quartier, sondages, conseil municipal.
- **Création de candidat** : nom, liste, sept curseurs de direction, choix de 3 à 5 promesses, crédibilité estimée.
- **Écran de fin** : bilan et choix (recharger, mode libre, nouvelle partie).
- **Administration** : files et délais par service.
- **Crise** : bandeau d'état, budgets d'urgence, critères de fin.

---

## N. Tests et critères d'acceptation

**Tests proposés, aucun exécuté dans cette phase.**

| ID | Objet | Critère |
|---|---|---|
| T-GOV-01 | Cahier §9 : la subvention finance les travaux après délai | Politique « rénovation » : aucune dépense pendant l'instruction, puis tranches |
| T-GOV-02 | Cahier §9 : la qualité des logements augmente | Qualité moyenne des logements ciblés en hausse à la fin |
| T-GOV-03 | Cahier §9 : le budget baisse | Écritures « politiques » égales au coût engagé ; solde en baisse d'autant |
| T-GOV-04 | Cahier §9 : les entreprises de construction recrutent | Postes de Bâtiment et travaux en hausse pendant les chantiers |
| T-GOV-05 | Cahier §9 : les habitants évaluent | Approbation des ménages ciblés en hausse ; résultat mesuré publié |
| T-GOV-06 | Grand livre | Σ des écritures = variation du solde chaque mois ; aucune écriture de `_money` hors `ledger.gd` et du chargement (contrôle du code) |
| T-GOV-07 | Impôt différé | Hausse d'impôt : recettes inchangées le jour même, en hausse le mois suivant ; attractivité en baisse après un mois |
| T-GOV-08 | Borne d'impôt | Aucun chemin (interface, dilemme) ne dépasse 20 |
| T-GOV-09 | Investissement par tranches | Équipement à 12 000 : tranches pendant le chantier ; tranche impossible → chantier suspendu |
| T-GOV-10 | Administration | Service Urbanisme à 0 agent → politiques bloquées en instruction |
| T-GOV-11 | Élection et direction du mandat | Approbation forcée à 0,3 → défaite de la liste du joueur ; la partie continue ; les objectifs affichés deviennent les promesses de la liste élue |
| T-GOV-21 | Cohérence avec l'élu | Décision contraire à la direction de l'élu → approbation de ses électeurs − 0,02 et crédibilité − 0,03 |
| T-GOV-15 | Vote selon les revendications | Quartier où « logement trop cher » domine : une liste qui promet des logements sociaux y gagne au moins 10 points de plus qu'ailleurs |
| T-GOV-16 | Candidat créé | Direction et promesses du joueur enregistrées ; promesse contraire à la direction → crédibilité − 0,1 |
| T-GOV-17 | Promesses mesurées | Critère atteint → promesse « tenue » ; crédibilité du sortant égale à la part tenue |
| T-GOV-18 | Deux tours | Aucune liste > 50 % → second tour entre les listes ≥ 10 % une semaine plus tard |
| T-GOV-19 | Partis fictifs | Aucun nom de parti ne correspond à un parti réel (liste contrôlée à la mise en œuvre) |
| T-GOV-20 | Fin par faillite | Tutelle 12 mois sans redressement → écran de fin ; redressement à 11 mois → pas de fin ; mode bac à sable → aucune fin ; aucune autre cause ne termine la partie |
| T-GOV-12 | Tutelle | 6 mois de solde négatif → tutelle, jeu non arrêté ; 3 mois positifs → levée |
| T-GOV-13 | Migration v10 → v11 | Emplacement 3 chargé ; contrats convertis ; solde identique |
| T-GOV-14 | Non-régression | `test_run` atteint TEST FIN ; bilan mensuel de la ville de référence à ± 5 % hors impôt foncier |

---

## O. Risques et limites

| Risque | Effet | Atténuation |
|---|---|---|
| Trop de leviers | Interface chargée | Catalogue court au départ ; politiques débloquées par paliers de population |
| Équilibre financier modifié (impôt foncier, salaires publics, tranches) | Villes existantes en difficulté | Taux foncier bas, migration des contrats, T-GOV-14 |
| Opinion opaque | Le joueur ne comprend pas une baisse | Chaque approbation montre ses trois causes principales |
| Objectifs imposés par un autre parti | Le joueur subit un programme qu'il n'a pas choisi | Rien n'est interdit ; effets politiques gradués ; possibilité de se représenter |
| Perception politique des partis | Gêne d'une partie des joueurs | Axes municipaux concrets, partis fictifs, aucune étiquette nationale ; directions réglables |
| Vote incompréhensible | Résultat ressenti comme arbitraire | Détail du score par quartier et par groupe après chaque élection |
| Mandat trop long ou trop court | Élections jamais vues ou trop fréquentes | Réglable ; décision §P |

**Limites.** Aucun calcul n'a été exécuté dans cette phase. Les paramètres [PI] seront calibrés en phases 7 et 8. Le dilemme « canicule » nomme un organisme réel : sa reformulation est proposée ici, elle sera faite à la mise en œuvre.

---

## P. Points de décision

**Réponses du propriétaire le 10 décembre 2026** : P5.8-D1 recommandation retenue ; P5.8-D3 recommandation retenue (mandat de 6 années de vie) ; P5.8-D4 recommandation retenue plus condition de fin (C.9) ; P5.8-D2 complétée par la vie politique (C.6) ; P5.8-D5 deux tours ; P5.8-D6 pas de fin à la défaite électorale (C.6 bis) ; P5.8-D7 seule la faillite durable termine la partie. **Phase validée le 10 décembre 2026.**

| ID | Question | Options | Recommandation |
|---|---|---|---|
| **P5.8-D1** | Budget | A : sections, investissements de plus de 5 000 par tranches ; B : catégories seulement | **A — retenue le 10 déc.** |
| **P5.8-D2** | Politiques et vie politique | Politiques comme données (catalogue de 12, crochets, « Bâtiment et travaux ») **et** partis fictifs à directions municipales, promesses mesurables, candidat créé par le joueur, vote selon les revendications réelles, événements politiques (C.6) | **Selon ta demande du 10 déc.** ; à confirmer avec la phase |
| **P5.8-D3** | Opinion et élections | A : approbation par groupe et quartier, mandat de 6 années de vie | **A — retenue le 10 déc.** |
| **P5.8-D4** | Crises et faillite | A : état de crise, tutelle au lieu de l'arrêt ; plus conditions de fin de partie (C.9) | **A + C.9 — retenue le 10 déc.** |
| **P5.8-D5** | Mode de scrutin | A : deux tours ; B : un seul tour | **A — retenue le 10 déc.** |
| **P5.8-D6** | Défaite électorale | Pas de fin de partie : la liste élue donne la direction politique (objectifs, missions) | **Décidé le 10 déc. par le propriétaire** (C.6 bis) |
| **P5.8-D7** | Autres conditions de fin | Seule la faillite durable (12 mois sous tutelle sans redressement) termine la partie ; « ville désertée » et « révocation » retirées | **Décidé le 10 déc. par le propriétaire** |
