"""Contrôle l'arbre des douze âges puis écrit docs/ARBRE_DES_AGES.md.
Usage : python3 outils/arbres/generer.py [dossier des fiches civ-1]"""
import itertools, os, re, sys
sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from donnees import AGES, ATTENTE, EQUIPES, EQUIPES_AGE, MONUMENTS, VICTOIRES, ZONES
ROM = "I II III IV V VI VII VIII IX X XI XII".split()
UN = {"P": 1, "M": 2, "G": 4}; DUR = {"P": .5, "M": 1, "G": 2}; TN = {"P": "petite", "M": "moyenne", "G": "grande"}
PRINC = ["Matières", "Nourriture", "Transport", "Construction", "Savoir", "Combat"]
fautes = []; nf = 0
for a in AGES: a["evos"].sort(key=lambda e: e[0])
fiches = sys.argv[1] if len(sys.argv) > 1 else None

def besoins(a, x):
    for e in a["evos"]:
        if e[0] == x: return [e[2]] + e[3]
    for b in a["bats"]:
        if b[0] == x: return b[1]
    fautes.append(f"{a['n']} : « {x} » n'existe pas"); return []

def tout(a, liste, vu, pile=()):
    for x in liste:
        if x in pile: fautes.append(f"{a['n']} : boucle sur « {x} »"); return vu
        if x not in vu:
            tout(a, besoins(a, x), vu, pile + (x,)); vu.add(x)
    return vu

def fiche(a, genre, dossier, i):
    global nf
    if i in ("", "-") or not fiches: return
    k = ROM.index(a["n"]) + 1; nf += 1
    if not any(os.path.exists(f"{fiches}/{d}/{dossier}/Fiches/AGE{k:02d}_{genre}_{i}.json") for d in os.listdir(fiches) if d.startswith(f"Age-{k}_")):
        fautes.append(f"{a['n']} : fiche {genre} {i} absente")

for a in AGES:
    noms = [b[0] for b in a["bats"]]; codes = [e[0] for e in a["evos"]]
    if len(set(noms + codes)) != len(noms + codes): fautes.append(a["n"] + " : doublon")
    if a["base"] != noms[0] or a["bats"][0][1]: fautes.append(a["n"] + " : bâtiment principal")
    tout(a, noms + codes, set())
    for b in a["bats"]: fiche(a, "BAT", "Batiments", b[3])
    for c, nom, ou, dem, t, lig, gain, avec, f in a["evos"]:
        fiche(a, "TEC", "Technologies", f)
        if ou not in noms: fautes.append(f"{a['n']} {c} : lieu inconnu {ou}")
        if not re.search(r"\d|[Oo]uvre", gain): fautes.append(f"{a['n']} {c} : gain sans chiffre ni ouverture")
        for p in re.findall(r"(\d+) %", gain):
            if int(p) < 25: fautes.append(f"{a['n']} {c} : gain de {p} %")
        if re.search(r"pertes", gain): fautes.append(f"{a['n']} {c} : « pertes »")
        if not avec or any(x not in codes or x == c for x in avec): fautes.append(f"{a['n']} {c} : complément")
    manque = [l for l in PRINC if l not in [e[5] for e in a["evos"]]]
    if manque: fautes.append(f"{a['n']} : lignée absente {manque}")
    a["combi"] = []
    for co in itertools.combinations(a["voies"], a["choix"]) if a["choix"] else []:
        v = tout(a, a["oblig"] + [x for w in co for x in w[1]], set())
        ev = [e for e in a["evos"] if e[0] in v]
        a["combi"].append((len(ev), len(v) - len(ev), sum(UN[e[4]] for e in ev), sum(DUR[e[4]] for e in ev), v))
    if a["choix"] == 2:   # une voie ne doit pas être déjà remplie par le socle
        socle = tout(a, a["oblig"], set())
        for w in a["voies"]:
            if set(w[1]) <= socle: fautes.append(f"{a['n']} : voie gratuite « {w[0]} »")
            for w2 in a["voies"]:
                if w2 is not w and set(w2[1]) <= tout(a, w[1], set()) | socle: fautes.append(f"{a['n']} : « {w[0]} » donne aussi « {w2[0]} »")
# Zones : ouvertes une par une, dans l'ordre, au bon nombre d'habitants, avec un monument à chaque âge ensuite
PAR = {a["n"]: a for a in AGES}
entree = {ROM[k + 1]: int(re.sub(r"\D", "", a["pop"].split(",")[0]) or 0) for k, a in enumerate(AGES[:-1])}
rangs = [(ROM.index(z[1]), z[3]) for z in ZONES]
if rangs != sorted(set(rangs)): fautes.append("zones : ordre")
for i, z in enumerate(ZONES):
    a = PAR[z[1]]; k = ROM.index(z[1]); tout(a, z[4], set())
    if not entree[z[1]] <= z[3] < entree[ROM[k + 1]]: fautes.append(f"zone {z[0]} : {z[3]} habitants hors de l'âge {z[1]}")
    if MONUMENTS[z[1]][i] != z[4][0]: fautes.append(f"zone {z[0]} : le monument n'ouvre pas la zone")
    if not re.search(r"\d|tout de suite", z[7]): fautes.append(f"zone {z[0]} : pouvoir sans effet visible")
for n in ROM[2:]:
    if len(MONUMENTS[n]) != sum(r[0] <= ROM.index(n) for r in rangs): fautes.append(f"{n} : nombre de monuments")
    noms = [b[0] for b in PAR[n]["bats"]]
    for m in MONUMENTS[n]:
        if (m[0] == "*") == (m.lstrip("*") in noms): fautes.append(f"{n} : monument « {m} »")
# Équipes : elles arrivent avec la dernière zone, et leur bâtiment existe là où on le dit
if EQUIPES_AGE != ZONES[-1][1]: fautes.append("équipes : elles n'arrivent pas avec la dernière zone")
if len({q[0] for q in EQUIPES}) != len(EQUIPES): fautes.append("équipes : doublon")
JEU = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../bench/city_data.gd"), encoding="utf-8").read()
for q in EQUIPES:
    ici = {"arbre": q[3] in [b[0] for b in PAR[EQUIPES_AGE]["bats"]], "jeu": f'"full": "{q[3]}"' in JEU, "base": q[3] == PAR[EQUIPES_AGE]["base"]}
    if not all(q): fautes.append(f"équipe {q[0]} : case vide")
    if not ici.get(q[4]): fautes.append(f"équipe {q[0]} : bâtiment « {q[3]} » introuvable ({q[4]})")
if fautes:
    print("\n".join(fautes)); sys.exit(1)

OU = {"arbre": "", "jeu": " (jeu)", "base": " ★"}
mil = lambda x: f"{x:,}".replace(",", " ")
nb = lambda x: ("%g" % x).replace(".", ",")
E = sum(len(a["evos"]) for a in AGES); B = sum(len(a["bats"]) for a in AGES)
o = [f"""# Age Of Serenity : l'arbre des douze âges

**Statut : concept, à valider. Rien n'est programmé.** {E} évolutions, {B} bâtiments.
Fichier produit par `outils/arbres/generer.py` : corriger `outils/arbres/donnees.py`, pas ce document.

- L'Âge I suit le document du propriétaire du 23 décembre 2026. Les autres âges suivent les fiches civ-1.
- ★ = ajout proposé, absent du document (Âge I) ou des fiches (Âges II à XII).
- Tous les nombres sont des propositions, jamais essayées en partie.

## 1. Les règles

1. **Chaque évolution se sent.** Un gain visible d'au moins 25 %, ou une nouvelle possibilité. Jamais « réduit les pertes » comme seul effet.
2. **Chaque évolution se complète avec une autre.** Exemple de l'Âge I : sans recherche, un chasseur rapporte 20 viandes par minute ; 22,5 avec A1, 30 avec A2, 36 avec les deux.
3. **On recherche dans un bâtiment, contre des ressources et du temps.** Le bâtiment est occupé pendant ce temps, comme dans Age of Empires.
4. **Certains bâtiments en demandent un autre**, ou demandent une évolution.
5. **Le passage d'âge se recherche au bâtiment principal**, quand les conditions sont remplies. Si une condition tombe, la recherche attend, puis reprend.
6. **Rien ne disparaît.** Les bâtiments restent et se transforment. On ne revient pas à l'âge précédent.
7. **Une zone à la fois.** Elle s'ouvre quand faire la même chose à la main devient lassant (partie 3).

**Coûts.** Chaque âge a une unité de coût.

| Recherche | Coût | Durée |
|---|---|---|
| Petite | 1 unité | ½ jour (1 minute) |
| Moyenne | 2 unités | 1 jour (2 minutes) |
| Grande | 4 unités | 2 jours (4 minutes) |
| Passage d'âge | 8 unités | selon l'âge |

**Branches.** A : tronc commun. B et C : les voies vers l'âge suivant. D : spécialisations. E (F à l'Âge I) : combat. À l'Âge I, les branches D et E sont celles du document : élevage et agriculture. À l'Âge XII, F est la recherche extrême.

## 2. Vue d'ensemble

| Âge | Unité de coût | Évolutions | Minimum pour passer | Habitants pour passer | Passage |
|---|---|---|---|---|---|"""]
for a in AGES:
    n = sorted(c[0] for c in a["combi"])
    m = "dernier âge" if not n else str(n[0]) if n[0] == n[-1] else f"de {n[0]} à {n[-1]}"
    o.append(f"| {a['n']} {a['nom']} | {a['unite']} | {len(a['evos'])} | {m} | {a['pop'] or 'sans objet'} | {str(a['jours']) + ' jours' if a['jours'] else 'sans objet'} |")
tj = sum(a["jours"] for a in AGES)
o.append(f"\nLes onze recherches de passage durent {tj} jours, soit {tj*2//60} h {tj*2%60:02d} à vitesse normale. Elles remplacent les 185 jours « à tenir » de la première proposition, trop longs pour la dynamique d'Age of Empires.")
for k, a in enumerate(AGES):
    o.append(f"\n## Âge {a['n']} : {a['nom']}\n\n{a['depart']}\n\n**Bâtiment principal :** {a['base']}. **Unité de coût :** {a['unite']}.\n\n### Évolutions\n\n| Code | Évolution | Recherchée à | Demande | Taille | Ce que le joueur gagne | Avec |\n|---|---|---|---|---|---|---|")
    for c, nom, ou, dem, t, lig, gain, avec, f in a["evos"]:
        o.append(f"| {c} | {nom}{'' if f else ' ★'} | {ou} | {', '.join(dem) or 'rien'} | {TN[t]} | {gain} | {', '.join(avec)} |")
    o.append("\n### Bâtiments\n\n| Bâtiment | Demande | À quoi il sert |\n|---|---|---|")
    for nom, dem, role, f in a["bats"]:
        o.append(f"| {nom}{'' if f else ' ★'} | {' + '.join(dem) or 'rien'} | {role} |")
    if a["n"] in MONUMENTS:
        o.append("\n### Zones et monuments\n")
        for i, m in enumerate(MONUMENTS[a["n"]]):
            z = ZONES[i]; t = f"- **{z[0]} :** {m.lstrip('*')}{' ★' if m[0] == '*' else ''}"
            if z[1] == a["n"]: t += f". **Cette zone s'ouvre ici**, à {mil(z[3])} habitants. Demande : {' + '.join(z[4])}"
            o.append(t + ".")
    if a["n"] == EQUIPES_AGE:
        o.append(f"\n### Équipes dirigées\n\nLes civils sont autonomes. Le joueur dirige : {', '.join(q[0].lower() for q in EQUIPES)}. Détail en partie 3.")
    if a["choix"]:
        o.append(f"\n### Passage à l'Âge {ROM[k+1]}\n\n**Obligatoire**\n" + "\n".join("- " + r for r in a["regles"]))
        if a["n"] != "I": o.append(f"- {a['pop']} habitants.")
        o.append(f"\n**Au choix, {a['choix']} sur {len(a['voies'])}**\n" + "\n".join("- " + w[0] + "." for w in a["voies"]))
        o.append(f"\n**Recherche de passage :** 8 unités, {a['jours']} jours, à : {a['base']}.")
o.append("\n### Fin de partie\n\nL'Âge XII n'a pas de passage. Une seule de ces huit victoires suffit (seuils proposés ★).\n\n| Victoire | Condition |\n|---|---|")
o += [f"| {x} | {y} |" for x, y in VICTOIRES]
o.append(f"""
## 3. Du contrôle individuel au zonage

Validé par le propriétaire le 24 décembre 2026 : l'ordre des zones, les monuments et leurs pouvoirs. Les nombres restent à essayer.

**Quand chaque zone s'ouvre**

| Zone | Moment | Habitants | Demande | Pourquoi |
|---|---|---|---|---|""")
o += [f"| {z[0]} | {z[2]} | {mil(z[3])} | {' + '.join(z[4])} | {z[5]} |" for z in ZONES]
o.append("\n**Le monument de chaque zone, d'âge en âge** (★ = nouvelle forme, absente des bâtiments de l'âge)\n\n| Âge | " + " | ".join(z[0] for z in ZONES) + " |\n|---|" + "---|" * len(ZONES))
o += [f"| {n} | " + " | ".join((m.lstrip("*") + (" ★" if m[0] == "*" else "")) for m in MONUMENTS[n] + [" "] * (len(ZONES) - len(MONUMENTS[n]))) + " |" for n in ROM[2:]]
o.append(f"""
- Un seul monument par zone et par ville. Il se transforme sur place : le joueur n'a pas de nouvel emplacement à trouver.
- Une forme ★ arrive avec le passage d'âge. Les autres arrivent quand le bâtiment de ce nom est permis dans son âge.

**Le pouvoir de chaque monument** (lancé par le joueur, puis {ATTENTE} jours d'attente)

| Zone | Pouvoir | Effet |
|---|---|---|""")
o += [f"| {z[0]} | {z[6]} | {z[7]} |" for z in ZONES]
o.append("""
**Comment une zone vit**
1. Le joueur trace la zone. Il ne pose plus ces bâtiments un par un.
2. Des habitants sans travail viennent y bâtir et y travailler seuls. Ils quittent alors le contrôle direct.
3. Les bâtiments d'une zone ont l'aspect de l'âge et changent avec lui.
4. Ce qui a été posé à la main reste.

**Qui le joueur dirige**
- Âges I et II : tout le monde, un par un, comme dans Age of Empires.
- Âges III à V : ceux dont la zone n'est pas encore ouverte.
- À partir de l'Âge VI et des bureaux : les civils sont autonomes. Le joueur dirige les six équipes de la ville, ci-dessous.
- À tous les âges : les soldats.

**Les équipes de la ville, à partir de l'Âge VI** (validées par le propriétaire le 24 décembre 2026)

| Équipe | Clic droit sur | Résultat | Départ |
|---|---|---|---|
""" + "\n".join(f"| {q[0]} | {q[1]} | {q[2]} | {q[3]}{OU[q[4]]} |" for q in EQUIPES) + """

(jeu) = service déjà dans le jeu, à ajouter à l'arbre. ★ = ma proposition.

- **Automatiques par défaut.** Les équipes travaillent seules. Dès que le joueur leur donne un ordre, elles lui obéissent. L'ordre fini, elles reprennent leur service.
- **Pourquoi automatiques :** dans le jeu actuel, un malaise doit être soigné en 25 secondes et un incendie atteint en 40 secondes.
- **Sélection, groupes et ordres à la suite :** comme dans Age of Empires.
- **Ce que le joueur apporte :** placer une équipe avant un problème, la regrouper dans un quartier, choisir l'urgence qui passe en premier.
- **Éboueurs :** ils reçoivent un quartier, pas des ordres un par un.
- **Ouvriers des travaux publics :** ils bâtissent ce que le joueur pose encore à la main (mines, gares, forts). Ce sont les héritiers des 8 premières personnes.

**Densité.** Basse à l'ouverture, moyenne à l'Âge VI (Logement ouvrier), haute à l'Âge VII (Béton armé). À l'Âge IX, les robots font travailler les zones la nuit (IA embarquée).

**Sur un nouveau monde, à partir de l'Âge X.** On recommence avec 8 astronautes dirigés un par un, comme les 8 personnes de l'Âge I. Les cinq zones s'y ouvrent à nouveau dans le même ordre, avec 10 fois moins d'habitants ★ : """ + ", ".join(mil(z[3] // 10) for z in ZONES[:-1]) + f" puis {mil(ZONES[-1][3] // 10)}.")
o.append("\n## 4. Les lignées, d'âge en âge\n\nL'arbre s'allonge au lieu d'exploser : chaque lignée continue celle de l'âge précédent.\n")
for l in PRINC:
    o.append(f"**{l}**\n" + "\n".join(f"- {a['n']} : " + ", ".join(e[1] for e in a["evos"] if e[5] == l) for a in AGES) + "\n")
p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../docs/ARBRE_DES_AGES.md")
open(p, "w", encoding="utf-8").write("\n".join(o))
print(E, "évolutions,", B, "bâtiments,", nf, "fiches vérifiées, 0 faute ; passages", tj, "jours")
for a in AGES:
    if a["combi"]: print(a["n"], "évolutions min/max", min(c[0] for c in a["combi"]), max(c[0] for c in a["combi"]), "sur", len(a["evos"]), "| jours de recherche", nb(min(c[3] for c in a["combi"])), "à", nb(max(c[3] for c in a["combi"])))
